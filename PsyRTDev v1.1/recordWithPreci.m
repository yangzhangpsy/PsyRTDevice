function [audioData, timingInfo] = recordWithPreciseMarkers(recordDuration, markerFreq, recordDevice, playDevice)  
% recordWithPreciseMarkers - 使用PsychPortAudio进行精确时间控制的录音和播放标记  
%  
% 输入参数:  
%   recordDuration - 录音持续时间 (秒)  
%   markerFreq     - 标记音频率 (Hz)，默认为1000Hz  
%   recordDevice   - 录音设备ID，默认为[]使用系统默认设备  
%   playDevice     - 播放设备ID，默认为[]使用系统默认设备  
%  
% 输出参数:  
%   audioData      - 录制的音频数据  
%   timingInfo     - 包含所有精确时间戳的结构体，字段包括:  
%                    .recordStartTime - 录音开始时间  
%                    .recordStopTime  - 录音结束时间  
%                    .marker1Time     - 第一个标记音实际开始时间  
%                    .marker2Time     - 第二个标记音实际开始时间  
%                    .marker1Planned  - 第一个标记音计划开始时间  
%                    .marker2Planned  - 第二个标记音计划开始时间  

% 参数默认值处理  
if nargin < 1  
    recordDuration = 5; % 默认录制5秒  
end  
if nargin < 2  
    markerFreq = 1000; % 默认1000Hz的纯音  
end  
if nargin < 3  
    recordDevice = []; % 默认使用系统默认设备  
end  
if nargin < 4  
    playDevice = []; % 默认使用系统默认设备  
end  

% 初始化PsychPortAudio  
InitializePsychSound(1); % 1表示精确时间模式  

% 获取设备信息（调试用）  
devices = PsychPortAudio('GetDevices');  
fprintf('可用音频设备:\n');  
for i = 1:length(devices)  
    fprintf('设备 %d: %s (输入通道:%d, 输出通道:%d)\n', ...  
        i-1, devices(i).DeviceName, devices(i).NrInputChannels, devices(i).NrOutputChannels);  
end  

% 设置高精度模式  
latencyClass = 2; % 2=以低延迟为优先  
recSampleRate = 48000; % 采样率48kHz提供良好的时间分辨率  

% 打开录音设备 (模式2表示录音)  
pahandleRec = PsychPortAudio('Open', recordDevice, 2, latencyClass, recSampleRate, 1);  

% 打开播放设备 (模式1表示播放)  
pahandlePlay = PsychPortAudio('Open', playDevice, 1, latencyClass, recSampleRate, 1);  

% 创建50ms的标记纯音  
markerDuration = 0.05; % 50毫秒  
nSamples = round(markerDuration * recSampleRate);  
t = (0:nSamples-1) / recSampleRate;  
markerSound = sin(2 * pi * markerFreq * t);  

% 应用余弦淡入淡出以避免爆音  
fadeTime = 0.005; % 5毫秒  
fadeSamples = round(fadeTime * recSampleRate);  
fadeWindow = 0.5 * (1 - cos(pi * (0:fadeSamples-1) / fadeSamples));  
markerSound(1:fadeSamples) = markerSound(1:fadeSamples) .* fadeWindow;  
markerSound(end-fadeSamples+1:end) = markerSound(end-fadeSamples+1:end) .* fliplr(fadeWindow);  

% 初始化时间戳结构体  
timingInfo = struct();  

% 准备录音缓冲区 - 预分配足够大的缓冲区  
bufferSize = ceil(recordDuration * 1.2); % 额外20%缓冲  
PsychPortAudio('GetAudioData', pahandleRec, bufferSize);  

% 填充播放缓冲区  
PsychPortAudio('FillBuffer', pahandlePlay, markerSound);  

% 同步启动时间点 (稍微延迟以确保准备好)  
startDelay = 0.2; % 200ms准备时间  
timingInfo.marker1Planned = GetSecs() + startDelay;  

% 开始录音 - 确保比播放先开始  
recStartTime = PsychPortAudio('Start', pahandleRec, 1, timingInfo.marker1Planned - 0.05, 1);  
timingInfo.recordStartTime = recStartTime;  
fprintf('录音开始于: %.6f\n', recStartTime);  

% 播放第一个标记音并等待完成  
timingInfo.marker1Time = PsychPortAudio('Start', pahandlePlay, 1, timingInfo.marker1Planned, 1);  
fprintf('标记音1开始于: %.6f\n', timingInfo.marker1Time);  
PsychPortAudio('Stop', pahandlePlay, 1); % 等待播放完成  

% 计算第二个标记音的播放时间  
timingInfo.marker2Planned = recStartTime + recordDuration - markerDuration - 0.01;  

% 等待直到接近结束标记时间  
WaitSecs(recordDuration - markerDuration - 0.1);  

% 重新填充播放缓冲区并播放第二个标记音  
PsychPortAudio('FillBuffer', pahandlePlay, markerSound);  
timingInfo.marker2Time = PsychPortAudio('Start', pahandlePlay, 1, timingInfo.marker2Planned, 1);  
fprintf('标记音2开始于: %.6f\n', timingInfo.marker2Time);  
PsychPortAudio('Stop', pahandlePlay, 1); % 等待播放完成  

% 确保录制包含整个第二个标记音  
WaitSecs(markerDuration + 0.05);  

% 停止录音  
timingInfo.recordStopTime = PsychPortAudio('Stop', pahandleRec);  
fprintf('录音结束于: %.6f\n', timingInfo.recordStopTime);  

% 计算精确的录音时长  
timingInfo.recordDuration = timingInfo.recordStopTime - timingInfo.recordStartTime;  
fprintf('实际录音时长: %.6f秒\n', timingInfo.recordDuration);  

% 计算标记时间精度  
timingInfo.marker1Precision = timingInfo.marker1Time - timingInfo.marker1Planned;  
timingInfo.marker2Precision = timingInfo.marker2Time - timingInfo.marker2Planned;  
fprintf('标记音1时间精度: %.6f毫秒\n', timingInfo.marker1Precision * 1000);  
fprintf('标记音2时间精度: %.6f毫秒\n', timingInfo.marker2Precision * 1000);  

% 获取录音数据  
[audioData, ~, ~, ~] = PsychPortAudio('GetAudioData', pahandleRec);  

% 清理资源  
PsychPortAudio('Close', pahandleRec);  
PsychPortAudio('Close', pahandlePlay);  

% 可选：绘制录制的波形及标记位置  
time = (0:length(audioData)-1) / recSampleRate;  
figure;  
plot(time, audioData);  
hold on;  

% 标记录音中的标记音预期位置  
marker1Offset = timingInfo.marker1Time - timingInfo.recordStartTime;  
marker2Offset = timingInfo.marker2Time - timingInfo.recordStartTime;  
yLim = ylim();  
plot([marker1Offset, marker1Offset], yLim, 'r--', 'LineWidth', 2);  
plot([marker2Offset, marker2Offset], yLim, 'g--', 'LineWidth', 2);  

title('录制的音频波形与标记时间');  
xlabel('时间 (秒)');  
ylabel('振幅');  
legend('录音信号', '起始标记', '结束标记');  
grid on;  

% 添加标记时间标注  
text(marker1Offset, yLim(2)*0.9, sprintf('标记1: %.3fs', marker1Offset), 'Color', 'r');  
text(marker2Offset, yLim(2)*0.8, sprintf('标记2: %.3fs', marker2Offset), 'Color', 'g');  
end  