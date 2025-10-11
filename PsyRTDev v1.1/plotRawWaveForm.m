function plotRawWaveForm(filename)
loadedData = load(filename);

fs = loadedData.soundDevs.fs;                               % Sampling frequency
recordedAudioData = loadedData.recordedAudio;               % Recorded audio data
allRespOnsetTimes = [loadedData.response(:).respOnsetTime]; % Response onset times
allOnsetTimes = [loadedData.response(:).onsetTime]; % Response onset times
startTime         = loadedData.audioStartTime;              % Start time in seconds
predictedLatency = loadedData.statusEnd.PredictedLatency;


% audioEndTime = mean([loadedData.audioAfterStopTime,loadedData.audioBeforeStopSignTime]);

% fs = size(recordedAudioData,2)/(audioEndTime - startTime);


allRespOnsetBins = round((allRespOnsetTimes - startTime + predictedLatency) * fs);
allOnsetTimesBin = round((allOnsetTimes - startTime + predictedLatency) * fs);


figure()  
set(gcf, 'Name','Raw Waveform');  
plot(recordedAudioData);  
hold on  

yAxis = ylim;

% 绘制响应时间stem图并保存句柄  
hResp = stem(allRespOnsetBins, ones(size(allRespOnsetBins))*yAxis(2)*0.8, 'LineWidth',2);  
hOnset = stem(allOnsetTimesBin, ones(size(allOnsetTimesBin))*yAxis(1)*0.8, 'Color',[0 0 1], 'LineWidth',2);  

% 添加X数值标签  
addXLabels(hResp, 0.05);  % 在响应stem上方0.25处显示  
addXLabels(hOnset, -0.05); % 在onset stem下方-0.15处显示  

% 保持原有图例  
legend({'Raw Waveform','Recorded Responses'});  

% 添加标签的嵌套函数  
function addXLabels(hStem, yOffset)  
    % 获取stem数据  
    xData = hStem.XData;  
    yData = hStem.YData;  
    
    % 遍历每个数据点添加文本  
    for i = 1:numel(xData)  
        text(xData(i), yData(i)+yOffset, num2str(i),...  
            'HorizontalAlignment','center',...  
            'VerticalAlignment','middle',...  
            'FontSize',8,...  
            'Color',hStem.Color)  
    end  
end  
end  