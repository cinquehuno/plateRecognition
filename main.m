% --- main.m ---
clear; clc;

disp('=== 车牌识别系统启动 ===');

% 1. 确保CNN模型已加载（如果没有，会自动开始训练并保存）
net = train_cnn_model();

% 2. 读取测试图片
testImgPath = 'test_car.jpg'; % 替换为你的测试图片路径
img = imread(testImgPath);

% 显示原图
figure;
subplot(3,1,1);
imshow(img); title('原图');

% 3. 车牌定位与截取 (深度学习)
plateImg = detect_and_crop_plate(img);
subplot(3,1,2);
imshow(plateImg); title('截取的车牌');

% 4. 字符分割 (双边滤波 + Canny)
charImages = segment_characters(plateImg);

% 可视化分割结果
subplot(3,1,3);
for i = 1:length(charImages)
    subplot(3, length(charImages), 2*length(charImages) + i);
    imshow(charImages{i});
end
sgtitle('字符分割结果');

% 5. 字符识别 (CNN)
if ~isempty(charImages)
    plateStr = recognize_characters(charImages, net);
    disp(['识别结果: ', plateStr]);
    msgbox(['车牌号: ', plateStr], '识别成功');
else
    disp('未能成功分割出字符。');
end