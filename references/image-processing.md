# 图像处理算法

> `image` 包 2.20.0（✅ 已装已实测），MATLAB Image Processing Toolbox 兼容度高。

## 加载

```matlab
pkg("load", "image");
```

## 常用操作映射

| 任务 | 函数（✅ 实测可用） |
|---|---|
| 读/写图像 | `imread` / `imwrite` |
| 缩放/旋转 | `imresize` / `imrotate` |
| 滤波/卷积 | `imfilter`（均值/高斯/锐化核用 `fspecial` 风格自写） |
| 边缘检测 | `edge(img, 'sobel'/'canny'/'prewitt')` |
| 加噪 | `imnoise(img, 'gaussian'/'salt & pepper')` |
| 二值化 | `graythresh`（Otsu 自动阈值）+ `im2bw` |
| 直方图 | `imhist` |
| 连通域标记 | `bwlabel`（✅ 实测 exist=3） |
| 形态学 | `imerode` / `imdilate` / `imopen` / `imclose` |
| 颜色空间 | `rgb2gray` / `rgb2hsv` |

## 标准工作流

```matlab
pkg("load", "image");
img = imread('input.png');
gray = rgb2gray(img);                    % 灰度化(若为彩色)
thr = graythresh(gray);                  % Otsu 阈值(0-1)
bw  = im2bw(gray, thr);                  % 二值化
bw2 = imopen(bw, ones(5));               % 开运算去小噪点
[lbl, n] = bwlabel(bw2);                 % 连通域计数
edges = edge(gray, 'canny');             % 边缘
imwrite(edges, 'edges.png');
```

## 出图

图像数组直接 `imshow(img)`；headless 场景用 `imagesc(gray)` + `colormap(gray)` + `sim_fig`/`sim_export` 管道（颜色图会保存在 PNG 里）。

## 限制与替代

- 无 `imfindcircles`/`vision` 系（机器视觉/目标检测**超范围**，如实告知）
- 特征提取类（SIFT/ORB）无实现——简单场景用 `corner` 或模板相关 `normxcorr2`
- 大图像注意内存：uint8 转 double 增 8 倍，灰度优先

## 验证规范

二值化/分割结果用连通域数量与面积分布做 sanity check；噪声抑制用前后 PSNR/SSIM（自写 PSNR：`10*log10(255^2/mse)`）。
