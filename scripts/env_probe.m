function info = env_probe ()
  % ENV_PROBE 探测当前 MATLAB/Octave 环境与可用仿真资源
  %
  % 用法:
  %   info = env_probe();
  %   disp(info);
  %
  % 返回结构体字段:
  %   .name        'Octave' 或 'MATLAB'
  %   .is_octave   逻辑值
  %   .version     版本字符串
  %   .packages    struct，字段为包名，值为逻辑值（已安装且已加载）
  %   .funcs       struct，字段为函数名，值为 exist() 结果
  %   .graphics    可用图形工具箱 cell 数组（仅 Octave）

  info = struct ();
  info.is_octave = (exist ('OCTAVE_VERSION', 'builtin') ~= 0);

  if info.is_octave
    info.name = 'Octave';
  else
    info.name = 'MATLAB';
  end
  info.version = version ();

  %% ---- 包状态（仅 Octave 有 pkg 机制） ----
  want_pkgs = {'control', 'signal', 'optim', 'statistics', 'ga'};
  pkgs = struct ();
  if info.is_octave
    lst = pkg ('list');
    installed = {};
    for k = 1:numel (lst)
      installed{end+1} = lst(k).name;  %#ok<AGROW>
    end
    for k = 1:numel (want_pkgs)
      idx = find (strcmp (installed, want_pkgs{k}), 1);
      if isempty (idx)
        pkgs.(want_pkgs{k}) = false;
      else
        pkgs.(want_pkgs{k}) = lst(idx).loaded;
      end
    end
  else
    % MATLAB 用 license 检测工具箱
    lic_map = {'control', 'Control_Toolbox'; 'signal', 'Signal_Toolbox'; ...
               'optim', 'Optimization_Toolbox'; 'statistics', 'Statistics_Toolbox'};
    for k = 1:size (lic_map, 1)
      try
        pkgs.(lic_map{k,1}) = (license ('test', lic_map{k,2}) == 1);
      catch
        pkgs.(lic_map{k,1}) = false;
      end
    end
    pkgs.ga = false;   % MATLAB 的 GA 在 Global Optimization Toolbox
  end
  info.packages = pkgs;

  %% ---- 关键函数可用性 ----
  probe = {'tf', 'ss', 'bode', 'step', 'lsim', 'rlocus', 'lqr', 'kalman', ...
           'margin', 'butter', 'cheby1', 'filtfilt', 'pwelch', 'specgram', ...
           'fir1', 'fminunc', 'fmincon', 'fsolve', 'ga', 'ode45'};
  fns = struct ();
  for k = 1:numel (probe)
    fns.(probe{k}) = exist (probe{k});
  end
  info.funcs = fns;

  %% ---- 图形工具箱（仅 Octave） ----
  if info.is_octave
    info.graphics = available_graphics_toolkits ();
  else
    info.graphics = {'matlab-default'};
  end

  %% ---- 汇总提示 ----
  fprintf ('环境: %s %s\n', info.name, info.version);
  if info.is_octave
    missing_pkgs = {};
    fn = fieldnames (pkgs);
    for k = 1:numel (fn)
      if ~pkgs.(fn{k})
        missing_pkgs{end+1} = fn{k};  %#ok<AGROW>
      end
    end
    if isempty (missing_pkgs)
      fprintf ('所需包: 全部可用\n');
    else
      fprintf ('缺失包: %s\n', strjoin (missing_pkgs, ', '));
      fprintf ('安装命令: pkg install -forge <包名>\n');
    end
  end
end
