function Y = bp_predict(net, X)
  % BP_PREDICT 前向预测, 网络由 bp_nn/bp_train 得到
  % X : N×d 输入, 返回 N×m 输出

  X = X';
  n = size(X, 2);
  A = X;
  for l = 1:net.L
    Z = net.W{l} * A + net.b{l} * ones(1, n);
    if l < net.L
      A = net.act(Z);
    else
      A = net.out_act(Z);
    end
  end
  Y = A';
end
