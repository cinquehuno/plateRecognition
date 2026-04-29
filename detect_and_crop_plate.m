% --- detect_and_crop_plate.m (颜色+边缘 双重过滤版) ---
function plateImg = detect_and_crop_plate(img)
    debugMode = true; 
    
    % --- 1. 颜色魔法：转入 HSV 空间寻找“车牌蓝” ---
    % HSV 空间对光照的抵抗力比 RGB 强得多
    hsvImg = rgb2hsv(img);
    H = hsvImg(:,:,1); % 色相 (纯蓝大概在 0.55 到 0.75 之间)
    S = hsvImg(:,:,2); % 饱和度
    V = hsvImg(:,:,3); % 明亮度
    
    % 制作“蓝色遮罩”：只保留满足蓝色范围的像素，其余变黑
    % 注意：如果你的图很暗，可以把 S 和 V 的阈值调低一点（比如 0.2）
    blueMask = (H > 0.55 & H < 0.75) & (S > 0.3) & (V > 0.3);
    
    % --- 2. 边缘检测 ---
    grayImg = rgb2gray(img);
    [~, threshold] = edge(grayImg, 'sobel');
    edgeImg = edge(grayImg, 'sobel', threshold * 0.5, 'vertical'); 
    
    % --- 3. 【核心爆发】：双剑合璧 ---
    % 将边缘图和蓝色遮罩进行“逻辑与”操作
    % 意思就是：我只承认那些“既是边缘，又是蓝色”的像素！车栅栏立刻被秒杀！
    combinedMask = edgeImg & blueMask;
    
    % --- 4. 形态学操作 ---
    % 因为现在杂音已经被颜色滤掉了 90%，我们可以放心大胆地把剩下的点糊起来了
    se = strel('rectangle', [5, 35]); 
    morphImg = imclose(combinedMask, se);
    
    % 用开运算把不小心连起来的细小噪点（比如一颗蓝色的螺丝钉）抹掉
    morphImg = bwareaopen(morphImg, 200); 
    
    % --- 5. 连通区域分析与截取 ---
    stats = regionprops(morphImg, 'BoundingBox', 'Area');
    bestBbox = [];
    maxArea = 0;
    
    for i = 1:length(stats)
        bbox = stats(i).BoundingBox;
        aspectRatio = bbox(3) / bbox(4); 
        area = stats(i).Area;
        
        % 放宽了一点长宽比和面积，因为结合颜色后，判断可以稍微“粗放”一点
        if aspectRatio > 2.0 && aspectRatio < 5.5 && area > 400
            if area > maxArea
                maxArea = area;
                bestBbox = bbox;
            end
        end
    end
    
    % 截取车牌
    if ~isempty(bestBbox)
        padding = 5;
        bestBbox(1) = max(1, bestBbox(1) - padding);
        bestBbox(2) = max(1, bestBbox(2) - padding);
        bestBbox(3) = bestBbox(3) + padding * 2;
        bestBbox(4) = bestBbox(4) + padding * 2;
        plateImg = imcrop(img, bestBbox);
    else
        plateImg = img; 
    end
    
    % --- 可视化：见证奇迹的时刻 ---
    if debugMode
        figure('Name', '破局法：颜色 + 边缘 双重过滤', 'Position', [100, 100, 800, 600]);
        subplot(2,2,1); imshow(img); title('1. 原图');
        subplot(2,2,2); imshow(blueMask); title('2. HSV 寻找蓝色区域');
        subplot(2,2,3); imshow(edgeImg); title('3. 纯边缘提取 (满屏杂音)');
        subplot(2,2,4); imshow(morphImg); title('4. 结合后闭运算 (世界清静了)');
        hold on;
        if ~isempty(bestBbox)
            rectangle('Position', bestBbox, 'EdgeColor', 'r', 'LineWidth', 2);
        end
        hold off;
        pause; 
    end
end