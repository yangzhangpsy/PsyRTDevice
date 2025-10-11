function [onsetBins, RawEpochData]= findOnsetBins(epochData, threshold, method, removeOutliers, isJackknifing)  
    % calculates the onset bins based on a given threshold and method.  
    %  
    % INPUTS:  
    %   epochData [n*m double] - Matrix where n is the number of time bins and m is the number of responses.  
    %   threshold [double]     - Threshold value (e.g., 0.4 combined with 'max' means 40% of the peak value).  
    %   method    [string]     - Method for threshold calculation. Options:  
    %                            'max', 'min', 'maxabs', 'allmaxabs', 'stdabs', 'std', or 'raw'.  
    %  
    % OUTPUT:  
    %   onsetBins [1*m double] - Array of onset bins for each response (1 per column of epochData).  
    %  
    % Written by Yang Zhang, 2025/2/23  

    % Set default va if not provided  
    if ~exist('threshold', 'var') || isempty(threshold)  
        threshold = 0.4;  
    end  

    % Set default method if not provided  
    if ~exist('method', 'var') || isempty(method)  
        method = 'allmaxabs';  
    end  


    % Set default removeOutliers if not provided  
    if ~exist('removeOutliers', 'var') || isempty(removeOutliers)  
        removeOutliers = true;  
    end  


    % Set default isJackknifing if not provided  
    if ~exist('isJackknifing', 'var') || isempty(isJackknifing)  
        isJackknifing = false;  
    end  

    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    %            begin
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% 
    % Apply the jackknifing pooling

    if contains(method, 'abs')
        RawEpochData = abs(epochData);
    else
        RawEpochData = epochData;
    end

    if isJackknifing
        for iCol = 1:size(epochData, 2)
            temp = RawEpochData;
            temp(:,iCol) = [];
            
            epochData(:,iCol) = mean(temp, 2);
        end
        epochData(:, end + 1) = mean(RawEpochData, 2);
    end

    RawEpochData = epochData;

    fprintf('onsettime find method: %s; isJackknifing:%d; threshold:%4.2f\n',method, isJackknifing, threshold);


    % Apply the specified method to epochData  
    switch method  
        case 'max'  
            epochData = epochData - max(epochData) * threshold;      % Subtract threshold of max value  
        case 'min'  
            epochData = epochData - min(epochData) * threshold;      % Subtract threshold of min value  
        case 'maxabs'  
            epochData = abs(epochData) - max(abs(epochData)) * threshold; % Subtract threshold of max absolute value  
        case 'allmaxabs'  
            epochData = abs(epochData) - max(abs(epochData(:))) * threshold; % Subtract threshold of max value in whole epochData
        case 'stdabs'  
            epochData = abs(epochData) ./ std(abs(epochData)) - threshold;     % Normalize by std of absoluted values and subtract threshold    
        case 'std'  
            epochData = epochData ./ std(epochData) - threshold;     % Normalize by std and subtract threshold  
        case 'raw'  
            epochData = epochData - threshold;                       % Subtract raw threshold  
        otherwise  
            error('Invalid method: choose from {''max'', ''min'', ''maxabs'', ''std'', ''raw''}.');  
    end  

    % Initialize onsetBins  
    onsetBins = zeros(1, size(epochData, 2)); % Preallocate for performance  
%     epochData = epochData >= 0;

    % Find the first bin that meets the condition for each response  
    for iEpoch = 1:size(epochData, 2)  
        % Find the first index where the condition is met  
        idx = find(epochData(:, iEpoch) >= 0, 1);  
%         fprintf('%d onsetbins: %d %d\n',iEpoch, idx,find(epochData(:, end) >= 0, 1) );
        if isempty(idx)  
            % If no index meets the condition, set onset bin to NaN  
            onsetBins(iEpoch) = NaN;  
        else  
            onsetBins(iEpoch) = idx; % Assign the first valid index  
        end  
    end

    

    if removeOutliers
        % exclude outliers >3*std
        outliersIdx = abs((onsetBins - mean(onsetBins,'omitnan'))/std(onsetBins,'omitnan')) > 3;

        if any(outliersIdx)
            fprintf('Find %d epochs out range of +-3SDs:\n', sum(outliersIdx));
        end

        onsetBins(outliersIdx) = NaN;
    end 

    if isJackknifing
        % extra each sub onsetime via the method suggested by Smulders 2010 psychophysiology, 47, 378-392
        % the last column is the mean of all trials
        rawOnsetBins = onsetBins;
        rawOnsetBins(end) = [];

        onsetBins(1:end - 1) = onsetBins(end)*(numel(onsetBins) - 1) - onsetBins(1:end - 1)*(numel(onsetBins) - 2);
        onsetBins(end) = [];
    
        % 计算众数（mode）
        modeValue = mode(onsetBins);
    
        % 定义异常阈值：绝对值 > 1.5 * 众数
        threshold = 1.5 * abs(modeValue);
    
        % 检测异常值
        outliers = onsetBins(abs(onsetBins) > threshold);

    
        % 发出警告（如果存在异常值）
        if ~isempty(outliers)
            warning('OnsetBins:Outliers', ...
                'Found %d outliers in Jackknifing onsetBins.\nPlease set isJackknifing = false', ...
                numel(outliers));
        end

        RawEpochData(:, end) = [];

%         fprintf('all data points: %d\n',size(epochData, 1));
%         fprintf('raw:%d ; last: %d;\n',rawOnsetBins, onsetBins);
    end 


end