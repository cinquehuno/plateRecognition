% --- recognize_characters.m ---
function plateText = recognize_characters(charImages, net)
    plateText = '';
    
    for i = 1:length(charImages)
        charImg = charImages{i};
        
        % 提取预测分类
        % 注意：CNN期望的输入可能需要调整形状或转为彩色，这取决于你在训练时的 inputSize
        predictedLabel = classify(net, charImg);
        
        % 拼接字符
        plateText = [plateText, char(predictedLabel)];
    end
end