% --- train_cnn_model.m (修复通道数不一致问题) ---
function net = train_cnn_model()
    modelFile = 'char_recognition_cnn.mat';
    
    % 判断模型是否已经存在
    if exist(modelFile, 'file')
        disp('检测到已训练的CNN模型，正在加载...');
        load(modelFile, 'net');
    else
        disp('未找到预训练模型，开始加载数据并训练...');
        
        % 1. 加载数据集 
        imds = imageDatastore('CharacterDataset', ...
            'IncludeSubfolders', true, 'LabelSource', 'foldernames');
        
        imdsTrain = imds; 
        
        % 2. 数据增强 
        augmenter = imageDataAugmenter( ...
            'RandRotation', [-5, 5], ...
            'RandXTranslation', [-2, 2], ...
            'RandYTranslation', [-2, 2]);
        
        inputSize = [32 32 1];
        
        % 【关键修复点在这里！】
        % 加入了 'ColorPreprocessing', 'rgb2gray'
        % 强行把所有混杂的3通道彩色图和1通道黑白图，全部统一步伐变成1通道灰度图！
        augimdsTrain = augmentedImageDatastore(inputSize, imdsTrain, ...
            'DataAugmentation', augmenter, ...
            'ColorPreprocessing', 'rgb2gray'); 
        
        % 3. 定义CNN网络结构
        numClasses = numel(categories(imdsTrain.Labels)); 
        layers = [
            imageInputLayer(inputSize, 'Name', 'input')
            
            convolution2dLayer(3, 16, 'Padding', 'same', 'Name', 'conv_1')
            batchNormalizationLayer('Name', 'bn_1')
            reluLayer('Name', 'relu_1')
            maxPooling2dLayer(2, 'Stride', 2, 'Name', 'maxpool_1')
            
            convolution2dLayer(3, 32, 'Padding', 'same', 'Name', 'conv_2')
            batchNormalizationLayer('Name', 'bn_2')
            reluLayer('Name', 'relu_2')
            maxPooling2dLayer(2, 'Stride', 2, 'Name', 'maxpool_2')
            
            dropoutLayer(0.3, 'Name', 'dropout') 
            
            fullyConnectedLayer(numClasses, 'Name', 'fc')
            softmaxLayer('Name', 'softmax')
            classificationLayer('Name', 'output')];
        
        % 4. 配置训练选项 
        options = trainingOptions('sgdm', ...
            'InitialLearnRate', 0.01, ...
            'MaxEpochs', 130, ...
            'Shuffle', 'every-epoch', ...
            'Verbose', false, ...
            'Plots', 'training-progress');
        
        % 5. 训练网络
        net = trainNetwork(augimdsTrain, layers, options);
        
        % 6. 保存模型
        save(modelFile, 'net');
        disp('模型训练完成并已保存为 char_recognition_cnn.mat');
    end
end