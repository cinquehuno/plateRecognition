% === 文件名: batch_test.m ===
% 作用：批量读取车尾图片，跑通全流程并可视化展示结果，方便排查定位问题

clear; clc; close all;
disp('=== 开始批量测试车牌识别系统 ===');

% 1. 加载训练好的 CNN 模型 (在循环外只加载一次，大幅节省时间)
modelFile = 'char_recognition_cnn.mat';
if exist(modelFile, 'file')
    load(modelFile, 'net');
else
    disp('【错误】找不到 char_recognition_cnn.mat 模型！请先运行 train_cnn_model 训练模型。');
    return;
end

% 2. 检查测试文件夹
testDir = 'TestImages'; 
if ~exist(testDir, 'dir')
    mkdir(testDir);
    disp(['已自动创建 ', testDir, ' 文件夹，请把测试照片放进去后重新运行！']);
    return;
end

files = dir(fullfile(testDir, '*.jpg')); 

if isempty(files)
    disp('【提示】TestImages 文件夹里没有找到 .jpg 图片，快去放几张进去吧！');
    return;
end

successCount = 0;

% 3. 开始循环处理每一张图片
for i = 1:length(files)
    imgName = files(i).name;
    imgPath = fullfile(testDir, imgName);
    img = imread(imgPath);
    
    fprintf('\n----------------------------------------\n');
    fprintf('正在处理第 %d/%d 张图片: %s\n', i, length(files), imgName);
    
    % --- 核心环节 1：定位与截取 (你刚替换的传统算法) ---
    plateImg = detect_and_crop_plate(img);
    
    % --- 核心环节 2：字符分割 ---
    charImages = segment_characters(plateImg);
    
    % --- 核心环节 3：CNN 识别 ---
    plateStr = '未识别出结果';
    if ~isempty(charImages)
        plateStr = recognize_characters(charImages, net);
        fprintf('--> 最终识别结果: %s\n', plateStr);
        successCount = successCount + 1;
    else
        fprintf('--> [失败] 定位到了区域，但未能成功分割出字符。\n');
    end
    
    % --- 可视化检查界面 ---
    % 弹出一个窗口，上面显示原图，下面显示截取出来的车牌，方便你肉眼评判算法到底框得准不准
    hFig = figure('Name', ['测试报告: ', imgName], 'Position', [100, 100, 600, 800]);
    
    subplot(2,1,1); 
    imshow(img); 
    title('原图', 'FontSize', 12);
    
    subplot(2,1,2); 
    imshow(plateImg); 
    title(['截取结果 | 识别出的字符: ', plateStr], 'FontSize', 14, 'Color', 'r');
    
    % 暂停 2 秒钟让你看一眼结果，然后自动关闭窗口处理下一张
    % 如果你想手动按空格键才进入下一张，请把下面这行改成： pause;
    pause(2); 
    if isvalid(hFig)
        close(hFig);
    end
end

fprintf('\n========================================\n');
fprintf('批量测试完毕！总计处理: %d 张，成功输出完整字符串: %d 张。\n', length(files), successCount);
disp('========================================');