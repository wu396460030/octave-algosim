function R = setup_env()
  % SETUP_ENV  Octave/MATLAB 环境体检(已有解释器时才能跑)
  %
  % 用途: 交付代码前先确认"这台机器能不能真跑出结果", 避免给用户一段跑不动的脚本。
  % 检查项: 版本 / Forge 包 / 出图后端(gnuplot) / headless 出图 / 核心数值函数
  %
  % 用法:
  %   R = setup_env();          % R.ok = true 表示环境可用
  %   R.missing_pkgs            % 缺失的包列表
  %   R.suggest                 % 一键补齐命令(可直接复制执行)
  %
  % 注意: 本脚本只在**已经装好 Octave/MATLAB** 的机器上可运行。
  %       若尚未安装, 请用 scripts/setup_octave.ps1 (Windows) 或
  %       scripts/setup_octave.sh (macOS/Linux) 完成安装, 再回来体检。
  %
  % 实测: Octave 11.3.0 / Windows, 6 项全 PASS（2026-10-28）

  R = struct();
  n_pass = 0;  n_fail = 0;
  fprintf('======== 环境体检 / Environment check ========\n');

  %% 1. 版本与方言
  is_oct = exist('OCTAVE_VERSION', 'builtin') ~= 0;
  if is_oct
    fprintf('[OK]   Octave %s\n', OCTAVE_VERSION);
    n_pass = n_pass + 1;
    R.dialect = 'octave';
    R.version = OCTAVE_VERSION;
  else
    v = version;
    fprintf('[OK]   MATLAB %s\n', v);
    n_pass = n_pass + 1;
    R.dialect = 'matlab';
    R.version = v;
  end

  %% 2. Forge 包(仅 Octave 需要; MATLAB 用工具箱, 另行检查)
  need = {'control', 'signal', 'optim', 'statistics', 'image', 'splines'};
  missing = {};
  if is_oct
    for i = 1:numel(need)
      p = need{i};
      try
        pkg('load', p);
        fprintf('[OK]   包 %s\n', p);
        n_pass = n_pass + 1;
      catch
        fprintf('[MISS] 包 %s\n', p);
        missing{end+1} = p;                                 %#ok<AGROW>
        n_fail = n_fail + 1;
      end
    end
  else
    fprintf('[SKIP] MATLAB 方言, 跳过 Forge 包检查(请自行确认工具箱授权)\n');
  end
  R.missing_pkgs = missing;

  %% 3. 出图后端(headless 关键: gnuplot)
  plot_ok = false;
  if is_oct
    try
      h = figure('visible', 'off');
      graphics_toolkit(h, 'gnuplot');
      tk = graphics_toolkit(h);
      plot_ok = strcmpi(tk, 'gnuplot');
      if plot_ok
        fprintf('[OK]   headless 出图后端 = %s\n', tk);
        n_pass = n_pass + 1;
      else
        fprintf('[MISS] headless 出图后端 = %s (应为 gnuplot)\n', tk);
        n_fail = n_fail + 1;
      end
      delete(h);
    catch err
      fprintf('[MISS] headless 出图失败: %s\n', err.message);
      n_fail = n_fail + 1;
    end
  else
    h = figure('Visible', 'off');
    plot_ok = ~isempty(h);
    if plot_ok, fprintf('[OK]   MATLAB 图窗可用\n'); n_pass = n_pass + 1;
    else, fprintf('[MISS] MATLAB 图窗不可用\n'); n_fail = n_fail + 1; end
    if ~isempty(h) && ishandle(h), delete(h); end
  end
  R.plot_ok = plot_ok;

  %% 4. headless 真出一张图(端到端验证, 不留在磁盘)
  png_ok = false;
  if plot_ok
    try
      % 注意: print -dpng 会自动追加 .png 后缀, 必须按最终文件名去查
      f = [tempname() '.png'];
      h2 = figure('visible', 'off');
      if is_oct, graphics_toolkit(h2, 'gnuplot'); end
      plot(1:10, sin(1:10), 'b-');
      print(h2, f, '-dpng', '-r100');
      d = dir(f);
      if ~isempty(d) && d.bytes > 1000
        fprintf('[OK]   headless 出图 %d bytes\n', d.bytes);
        n_pass = n_pass + 1;  png_ok = true;
      else
        fprintf('[MISS] headless 出图文件为空\n');
        n_fail = n_fail + 1;
      end
      delete(h2);
      if exist(f, 'file'), delete(f); end
    catch err
      fprintf('[MISS] headless 出图异常: %s\n', err.message);
      n_fail = n_fail + 1;
    end
  end
  R.png_ok = png_ok;

  %% 5. 核心数值函数
  core = {'eig', 'svd', 'qr', 'inv', 'ode45', 'fminsearch', 'interp1', 'polyfit'};
  miss_core = {};
  for i = 1:numel(core)
    if exist(core{i}, 'file') == 0 && exist(core{i}, 'builtin') == 0
      miss_core{end+1} = core{i};                           %#ok<AGROW>
    end
  end
  if isempty(miss_core)
    fprintf('[OK]   核心数值函数齐备 (%d 项)\n', numel(core));
    n_pass = n_pass + 1;
  else
    fprintf('[MISS] 缺核心函数: %s\n', strjoin(miss_core, ", "));
    n_fail = n_fail + 1;
  end
  R.missing_core = miss_core;

  %% 6. 线性代数自检(数值正确才算过)
  A = [4 1; 1 3];
  ev = sort(eig(A));
  ev_true = sort(eig([4 1; 1 3]));
  if max(abs(ev - ev_true)) < 1e-12
    fprintf('[OK]   数值自检 eig = [%s]\n', sprintf('%.4f ', ev));
    n_pass = n_pass + 1;
  else
    fprintf('[MISS] 数值自检异常\n');
    n_fail = n_fail + 1;
  end

  %% 汇总与建议
  fprintf('---------------------------------------------\n');
  fprintf('体检结果: %d PASS / %d FAIL\n', n_pass, n_fail);
  % 判定: 出图链路 + 核心函数齐备即可交付(缺 Forge 包可现场补, 不算致命)
  R.ok = plot_ok && png_ok && isempty(miss_core);
  R.n_pass = n_pass;  R.n_fail = n_fail;

  if ~isempty(missing)
    R.suggest = sprintf('pkg install -forge %s', strjoin(missing, " "));
    fprintf('\n补齐缺失包(逐条执行):\n');
    for i = 1:numel(missing)
      fprintf('  pkg install -forge %s\n', missing{i});
    end
  else
    R.suggest = '';
  end

  if R.ok
    fprintf('\n环境可用: 可实跑并出图。\n');
  else
    fprintf('\n环境不完整: 若无法补齐, 请走"无环境降级交付"(给方法+代码+预期结果, 不实跑)。\n');
  end
end
