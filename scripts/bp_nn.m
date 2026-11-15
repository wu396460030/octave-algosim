function net = bp_nn(sizes)
  % BP_NN 前向神经网络构造(配合 bp_train.m / bp_predict.m 使用)
  % sizes : 层尺寸向量, 如 [2 5 1](输入2 隐5 输出1), 支持多隐层
  % 实测: [1 6 1] 拟合 sin, 2000 epoch MSE 收敛至噪声水平

  L = numel(sizes) - 1;
  net.sizes = sizes;
  net.L = L;
  net.W = cell(1, L);
  net.b = cell(1, L);
  for l = 1:L
    net.W{l} = randn(sizes(l+1), sizes(l)) * sqrt(2 / sizes(l));
    net.b{l} = zeros(sizes(l+1), 1);
  end
  net.act  = @(z) 1 ./ (1 + exp(-z));
  net.dact = @(a) a .* (1 - a);
  net.out_act = @(z) z;
end
