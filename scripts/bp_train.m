function [net, hist] = bp_train(net, X, T, opts)
  % BP_TRAIN 反向传播训练(动量 SGD), 网络由 bp_nn 构造
  % 输入:
  %   net : bp_nn 返回的结构
  %   X   : N×d 输入(N 样本 d 维)
  %   T   : N×m 目标
  %   opts: .epochs(2000) .lr(0.01) .momentum(0.9) .seed
  % 输出: 更新后的 net 与每轮 MSE(history)
  % 实测: sin 拟合 2000 epoch 收敛至噪声水平

  if nargin < 4 || isempty(opts), opts = struct(); end
  epochs   = getdef(opts, 'epochs',   2000);
  lr       = getdef(opts, 'lr',       0.01);
  momentum = getdef(opts, 'momentum', 0.9);
  if isfield(opts, 'seed')
    rand('state', opts.seed);  randn('state', opts.seed);   % 两套发生器独立，都要播种
  end

  X = X';   T = T';
  n = size(X, 2);
  L = net.L;
  mW = cell(1, L);
  mb = cell(1, L);
  for l = 1:L
    mW{l} = zeros(size(net.W{l}));
    mb{l} = zeros(size(net.b{l}));
  end

  hist = zeros(epochs, 1);
  for ep = 1:epochs
    A = cell(1, L+1);
    A{1} = X;
    for l = 1:L
      Z = net.W{l} * A{l} + net.b{l} * ones(1, n);
      if l < L
        A{l+1} = net.act(Z);
      else
        A{l+1} = net.out_act(Z);
      end
    end

    E = A{L+1} - T;
    hist(ep) = mean(E(:) .^ 2);

    D = cell(1, L);
    D{L} = 2 * E / n;
    for l = L-1:-1:1
      D{l} = (net.W{l+1}' * D{l+1}) .* net.dact(A{l+1});
    end

    for l = 1:L
      gW = D{l} * A{l}';
      gb = sum(D{l}, 2);
      mW{l} = momentum * mW{l} - lr * gW;
      mb{l} = momentum * mb{l} - lr * gb;
      net.W{l} = net.W{l} + mW{l};
      net.b{l} = net.b{l} + mb{l};
    end
  end
end

function v = getdef(s, name, default)
  if isfield(s, name) && ~isempty(s.(name))
    v = s.(name);
  else
    v = default;
  end
end
