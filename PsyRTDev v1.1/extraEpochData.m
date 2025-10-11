function [epochData, fs, timeScale] = extraEpochData(resultsFile, timeWindow, highpassCutoff)  
% extracts epoch data from a results .mat file.  
%  
% INPUTS:  
%   resultsFile [string]     - Full filename of the results .mat file.  
%   timeWindow  [1x2 double] - Start and end time of the window in ms (e.g., [-70, 10]).  
%   highpassCutoff [double]  - High-pass filter cutoff frequency in Hz (default: 50 Hz).  
%  
% OUTPUTS:  
%   epochData [n x m double] - Matrix where n is the number of bins in the time window,  
%                              and m is the number of responses.  
%   fs        [double]       - Sampling frequency from the results file.  
%   timeScale [double]       - ratio of the **recorded audio duration** (in samples) to the **system-measured time interval** between start and stop signals.
% Written by Yang Zhang, 2025/2/23   

    % Set default timeWindow if not provided  
    if ~exist('timeWindow', 'var') || isempty(timeWindow)  
        timeWindow = [-70, 10]; % Default time window: -70 ms to 10 ms  
    end 

    % Set default highpassCutoff if not provided  
    if ~exist('highpassCutoff', 'var') || isempty(highpassCutoff)  
        highpassCutoff = 5; % Default high-pass cutoff in Hz  
    end  

    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    %            begin
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% 
    % Load the results file  
    try  
        loadedData = load(resultsFile);  
    catch ME  
        error('Failed to load resultsFile: %s', ME.message);  
    end  


    % Extract necessary variables from the loaded data  
    if isfield(loadedData, 'soundDevs')
        fs = loadedData.soundDevs.fs;                               % Sampling frequency  
        recordedAudioData = loadedData.recordedAudio;               % Recorded audio data 
        recordedDuration = numel(recordedAudioData) / fs;
        allRespOnsetTimes = [loadedData.response(:).respOnsetTime]; % Response onset times  
        startTime         = loadedData.audioStartTime;              % Start time in seconds 
        stopTime = (loadedData.beforeStopSignTime + loadedData.afterStopSignTime)/2.0;
        systemDuration = stopTime - startTime;
        timeScale = recordedDuration * 1.0 / systemDuration;
    else
        % for the code ran by bowen only!
        fs = loadedData.rec.freq;                                   % Sampling frequency
        recordedAudioData = loadedData.recordedAudioData;               % Recorded audio data  
        recordedDuration = numel(recordedAudioData) / fs;
        allRespOnsetTimes = [loadedData.response(:).respOnsetTime]; % Response onset times  
        startTime         = loadedData.secs.start;                  % Start time in seconds 
        timeScale = 1.0;
    end
    
    fprintf('Sampling rate: %6.2f\n',fs);
    if isfield(loadedData, 'xruns') && loadedData.xruns>0
        error('Xruns detected (count > 0), possibly caused by an incompatible audio device.');
    end
    
    if abs(timeScale - 1) >= 0.01 
        warning('Big mismatch between system duration and recorded duration detected.\nTimeline is calibrated, but a different PC or system is recommended.\n');
    end

    if recordedDuration < (allRespOnsetTimes(end) - startTime)
        error('The last response is outside the range of recorded audio. Please try another PC or system.');
    end

    % Apply high-pass filtering if required  
    if highpassCutoff > 0
        fprintf('4th-order high-pass filter applied (cutoff: %5.2f Hz)\n', highpassCutoff);
        [b, a] = butter(2, highpassCutoff / (fs / 2), 'high'); % 2nd-order Butterworth filter  
        recordedAudioData = filtfilt(b, a, recordedAudioData); % Zero-phase digital filtering  
    end  

    % Convert time window to bins  
    timeWindowInBins = round((timeWindow / 1000) * fs); % Convert ms to bins  

    % Calculate response onset bins  
    allRespOnsetBins = round((allRespOnsetTimes - startTime) * fs);  

    % Define range of bins for the time window  
    rangeBins = timeWindowInBins(1):timeWindowInBins(2);  

    % Preallocate epochData for performance  
    numResponses = numel(allRespOnsetBins);  
    numBins      = numel(rangeBins);  
    epochData    = zeros(numBins, numResponses);  

    % Extract epoch data for each response  
    for iResp = 1:numResponses  
        % Check for out-of-bounds indexing  
        startIdx = allRespOnsetBins(iResp) + rangeBins(1);  
        endIdx   = allRespOnsetBins(iResp) + rangeBins(end);  
        if startIdx < 1 || endIdx > size(recordedAudioData, 2)  
            error('Response index %d exceeds the boundaries of the recorded audio data.', iResp);  
        end 
        % Extract data for the current response  
        epochData(:, iResp) = recordedAudioData(1, allRespOnsetBins(iResp) + rangeBins);  
    end  
end