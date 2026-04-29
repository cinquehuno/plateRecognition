% --- segment_characters.m (精准切割 & 匹配CNN版) ---
function charImages = segment_characters(plateImg)
    % 调试开关，设为 true 可以看到电脑是怎么切字的
    debugMode = true; 
    
    % 1. 灰度化
    if size(plateImg, 3) == 3
        grayImg = rgb2gray(plateImg);
    else
        grayImg = plateImg;
    end
    
    % 2. 【核心修复 1】：二值化 (让输入数据和AI训练数据长得一模一样)
    % 车牌字是白色的，底是黑色的，二值化后字变成1，底变成0
    bwImg = imbinarize(grayImg); 
    
    % 3. 【核心修复 2】：边缘剃须刀 (切除车牌四周的边框和铆钉)
    % 把上下左右边缘的一圈像素强行涂黑，消除干扰
    [h, w] = size(bwImg);
    bwImg(1:round(h*0.1), :) = 0;      % 涂黑上方 15%
    bwImg(round(h*0.85):end, :) = 0;    % 涂黑下方 15%
    bwImg(:, 1:round(w*0.02)) = 0;      % 涂黑左侧 3%
    bwImg(:, round(w*0.98):end) = 0;    % 涂黑右侧 3%
    
    % 4. 抹除细小噪点 (面积小于 30 的白点直接删掉)
    bwImg = bwareaopen(bwImg, 30);
    
    % 5. 闭运算：稍微膨胀一下，把汉字断裂的笔画连起来
    % 使用稍微偏垂直的矩形，专门对付“川”、“浙”这种断开的字
    se = strel('rectangle', [6, 8]); 
    morphImg = imclose(bwImg, se);
    
    % 6. 连通区域分析
    stats = regionprops(morphImg, 'BoundingBox', 'Area');
    
    charImages = {};
    boxes = [];
    
    % 7. 【核心修复 3】：重新制定过滤规则
    for i = 1:length(stats)
        bbox = stats(i).BoundingBox;
        width = bbox(3);
        height = bbox(4);
        aspectRatio = width / height; 
        
        % 规则：
        % - 汉字较宽 (比例近乎1)，数字较窄 (比例大概0.4)，所以范围放宽到 0.15 ~ 1.2
        % - 字符的高度必须至少占据车牌高度的 40% (极大地排除了上下边框残留)
        if aspectRatio > 0.15 && aspectRatio < 1.2 && height > h * 0.4
            boxes = [boxes; bbox];
        end
    end
    
    % 8. 将字符按X坐标从左到右排序
    if ~isempty(boxes)
        [~, sortedIndices] = sort(boxes(:, 1));
        boxes = boxes(sortedIndices, :);
        
        for j = 1:size(boxes, 1)
            % 从干净的二值化图像中抠出字符
            singleChar = imcrop(bwImg, boxes(j, :));
            
            % 将逻辑值(logical)转换回 uint8 格式，也就是 0 和 255
            % 【极其重要】：这行代码让它彻底变回 CNN 认识的样子！
            singleChar = im2uint8(singleChar); 
            
            % 统一大小以适应CNN
            singleChar = imresize(singleChar, [32, 32]); 
            charImages{end+1} = singleChar;
        end
    end
    
    % --- 调试可视化 ---
    if debugMode
        figure('Name', '字符切割透视镜', 'Position', [200, 200, 700, 400]);
        
        subplot(2,1,1); 
        imshow(grayImg); 
        title('车牌原灰度图');
        
        subplot(2,1,2); 
        imshow(morphImg); 
        title(['共切出 ', num2str(size(boxes,1)), ' 个字符']);
        hold on;
        for k = 1:size(boxes, 1)
            rectangle('Position', boxes(k, :), 'EdgeColor', 'g', 'LineWidth', 2);
            text(boxes(k,1), boxes(k,2)-5, num2str(k), 'Color', 'r', 'FontSize', 12);
        end
        hold off;
        pause; % 记得按空格看下一张
    end
end