function [devicePrecision, allEpochData] = getRespDevPrecision(filenames, timeWindow, threshold, method, highpassCutoff, isJackknifing, isplot)
    % analyzes response device precision from epoch data.  
    %  
    % INPUTS:  
    %   filenames       - Cell array or string of filenames containing data.  
    %   timeWindow      - Time window for analysis (default: [-70, 10] ms).  
    %   threshold       - Threshold for onset detection (default: 0.4).  
    %   highpassCutoff  - High-pass filter cutoff frequency in Hz (default: 50 Hz). 
    %   isJackknifing   - using jackknifing procedure to handle the data or not (default: false)
    %  
    % OUTPUTS:  
    %   devicePrecision - Struct containing timing precision (mean and std).  
    %   allEpochData    - Concatenated epoch data from all files.  
    %  
    % Written by Yang Zhang, 2025/2/23  

    % Set default timeWindow if not provided  
    if ~exist('timeWindow', 'var') || isempty(timeWindow)  
        timeWindow = [-70, 10]; % Default time window: -70 ms to 10 ms  
    end  

    % Set default threshold if not provided  
    if ~exist('threshold', 'var') || isempty(threshold)  
        threshold = 0.05; % Default threshold for onset detection  
    end

    % Set default highpassCutoff if not provided  
    if ~exist('highpassCutoff', 'var') || isempty(highpassCutoff)  
        highpassCutoff = 50; % Default high-pass cutoff in Hz  
    end

    % Set default method if not provided  
    if ~exist('method', 'var') || isempty(method)  
        method = 'allmaxabs'; % Default max of the abs(data)
    end  

    % Set default isplot if not provided  
    if ~exist('isplot', 'var') || isempty(isplot)  
        isplot = true; 
    end  

    % Set default isJackknifing if not provided  
    if ~exist('isJackknifing', 'var') || isempty(isJackknifing)  
        isJackknifing = false; 
    end  

    % Ensure filenames is a cell array  
    if ischar(filenames) || isstring(filenames)  
        filenames = {filenames}; % Convert string to cell array  
    end

    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    %            begin
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%  

    % Initialize container for all epoch data  
    allEpochData = [];  

    % Loop through each file and extract epoch data  
    for iFile = 1:numel(filenames)  
        cFilename = filenames{iFile};  

        % Extract epoch data and sampling frequency  
         [epochData, fs, timeScale] = extraEpochData(cFilename, timeWindow, highpassCutoff);  


        % Check dimensions of epochData before concatenation  
        if isempty(allEpochData)  
            allEpochData = epochData; % Initialize with first file's data  
        else  
            if size(allEpochData, 1) ~= size(epochData, 1)  
                error('Dimension mismatch: epochData from %s does not match previous files.', cFilename);  
            end  
            allEpochData = [allEpochData, epochData]; % Concatenate data  
        end  
    end  

    % Find onset bins using the threshold  
    [onsetBins, allEpochData]= findOnsetBins(allEpochData, threshold, method, false, isJackknifing); 
    %           findOnsetBins(epochData, threshold, method, removeOutliers, isJackknifing)   

    % Compute device precision in milliseconds  

    onsetTimes = (onsetBins / fs)  * timeScale * 1000 + timeWindow(1); % Convert to ms and adjust for time window  

    % Store precision data in output struct  
    devicePrecision.data = onsetTimes;  
    devicePrecision.mean = mean(onsetTimes,'omitnan'); % Mean of onset times  
    devicePrecision.std  = std(onsetTimes,'omitnan');   % Standard deviation of onset times  

    if isplot
        figure();
        nNans = sum(isnan(onsetBins));
        
        if nNans > 0
            subplot(2,1,1);
        end
        
        
        plot(allEpochData(:,~isnan(onsetBins)));
        
        absY = max(max(abs(allEpochData)))*1.2;
        if ~(isnan(absY) || absY == 0)
            yMinMax = [-absY absY];
        else
            yMinMax = [-1 1];
        end

        hold on;
        plot([mean(onsetBins,'omitnan'),mean(onsetBins,'omitnan')],yMinMax, '-r');
        
        if timeWindow(1) < 0
            zeroBin = -timeWindow(1)/1000 * fs;
            plot([zeroBin,zeroBin],yMinMax, '-.b');
        end

        box off;

        xlabel('time (ms)');
        xlim([1, size(allEpochData,1)]);
        ylim(yMinMax);
        
        set(gca,'XTick',[1, size(allEpochData,1)],'XTickLabel',timeWindow);

        title(['Absolute delay: ', num2str(abs(devicePrecision.mean)),' ms; SD:', num2str(devicePrecision.std), 'ms; (Count: ', num2str(numel(onsetBins) - nNans), ')']);
        
        
        % plot nan epochs
        if nNans > 0
            subplot(2,1,2);
            
            
            plot(allEpochData(:,isnan(onsetBins)));
            hold on;
            if timeWindow(1) < 0
                zeroBin = -timeWindow(1)/1000 * fs;
                plot([zeroBin,zeroBin],yMinMax, '-.b');
            end
            
            box off;
            xlabel('time (ms)');
            xlim([1, size(allEpochData,1)]);
            ylim(yMinMax);
            set(gca,'XTick',[1, size(allEpochData,1)],'XTickLabel',timeWindow);
            
            title(['Epochs Without Onset Detection (Count: ', num2str(nNans), ')']);
        end
    end 
end