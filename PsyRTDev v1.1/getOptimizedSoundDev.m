function soundDevs = getOptimizedSoundDev(nChannels, isOutput)  
% Returns the most suitable audio device based on operating system and requirements  
%  
% Inputs:  
%   nChannels - Number of audio channels required  
%   isOutput  - Boolean flag, true for output devices (default), false for input devices  
%  
% Outputs:  
%   soundDevs - Struct containing information about the selected audio device  
%  
% Description:  
%   This function attempts to find the best audio device for the current operating system,  
%   prioritizing high-quality audio APIs. It checks multiple audio APIs in order of preference  
%   based on the operating system. If multiple devices are available, it allows the user to  
%   select one interactively.  
%  
% Examples:  
%   outputDevice = getOptimizedSoundDev(2, true);  % Get a stereo output device  
%   inputDevice = getOptimizedSoundDev(1, false);  % Get a mono input device  

% Set default value for isOutput if not provided  
if ~exist('isOutput','var')||isempty(isOutput)  
    isOutput = true;  
end  
InitializePsychSound(1); % Initialize the audio driver, require low-latency preinit  

if IsLinux  
    % First choice: ALSA - excellent performance and compatibility on Linux  
    soundDevs = PsychPortAudio('GetDevices',8);  
    
    % Second choice: JACK - excellent for professional audio on Linux  
    if isempty(soundDevs)  
        soundDevs = PsychPortAudio('GetDevices',12);  
    end  
    
    % OSS is less capable but not very widespread in use anymore  
    if isempty(soundDevs)  
        soundDevs = PsychPortAudio('GetDevices',12);  
    end  
    
elseif IsWin  
    % WASAPI - good performance on Windows  
    soundDevs = PsychPortAudio('GetDevices',13);  
    
    % WdMKS - acceptable alternative on Windows  
    if isempty(soundDevs)  
        soundDevs = PsychPortAudio('GetDevices',11);  
    end  
    
    % DirectSound: lower quality option  
    if isempty(soundDevs)  
        soundDevs = PsychPortAudio('GetDevices',1);  
    end  
    
    % MME: Last resort, very poor performance  
    if isempty(soundDevs)  
        soundDevs = PsychPortAudio('GetDevices',2);  
    end  
else  
    % Default API for macOS (Core Audio)  
    soundDevs = PsychPortAudio('GetDevices',5);  
end  

% Check if any devices were found  
if isempty(soundDevs)  
    error('No sound devices detected!');  
end  

% Filter devices based on requirements  
if numel(soundDevs) > 1  
    if isOutput  
        % Remove devices that can't output audio  
        soundDevs([soundDevs(:).NrOutputChannels]<1) = [];  
    else  
        % Remove devices that can't record audio  
        soundDevs([soundDevs(:).NrInputChannels]<1) = []; % Remove all output-only devices  
        soundDevs([soundDevs(:).NrInputChannels]>4) = []; % Remove devices with more than 4 recording channels  
    end  
    
    % If multiple devices remain after filtering, prompt user to select one    
    if numel(soundDevs) > 1
        if exist('filename_DevInfo.mat','file')
            load('filename_DevInfo.mat', 'selectedAudioIndex');
        end

        if exist('selectedAudioIndex','var') && ismember(selectedAudioIndex, [soundDevs(:).DeviceIndex]) 
            fprintf('Find useable selectedAudioIndex from the history file, will use it directly here.\n');
        else
            % Calculate maximum length of device names for formatting
            maxDevNames = max(cellfun(@numel, {soundDevs(:).DeviceName}));

            % Display available devices
            fprintf('%s\n','=========================== sound record device info ===============================');

            formatSting = ['Index: %2d; Name: %',num2str(maxDevNames),'s; nInputChannels: %3d; nOutputChannels: %3d; fs: %d\n'];
            for iDev = 1:numel(soundDevs)
                fprintf(formatSting,soundDevs(iDev).DeviceIndex, soundDevs(iDev).DeviceName, soundDevs(iDev).NrInputChannels, soundDevs(iDev).NrOutputChannels, soundDevs(iDev).DefaultSampleRate);
            end
            fprintf('%s\n','====================================================================================');

            % Prompt user to select a device and validate the input
            selectedIndexStr = input('Multiple recording devices detected (see details above). Please enter a DeviceIndex number to select a device:','s');

            while ~ismember(str2double(selectedIndexStr), [soundDevs(:).DeviceIndex])
                fprintf('The input number [%s] is incorrect, it should be one of [%s]\n',selectedIndexStr,num2str([soundDevs(:).DeviceIndex]));
                selectedIndexStr = input('Multiple recording devices detected (see details above). Please enter a DeviceIndex number to select a device:','s');
            end

            % Extract the selected device
            selectedAudioIndex = str2double(selectedIndexStr);


%             save(fullfile(cFolder, 'filename_DevInfo.mat'),'selectedAudioIndex');
        end
        devIdx = [soundDevs(:).DeviceIndex] == selectedAudioIndex;
        soundDevs   = soundDevs(devIdx);
    end

    % Check if the device has enough channels for the requested operation  
    if isOutput  
        devNrChannels = soundDevs.NrOutputChannels;  
    else  
        devNrChannels = soundDevs.NrInputChannels;  
    end  

    % Verify the device has enough channels  
    if nChannels > devNrChannels  
        error('Number of channels: %d is out of the range of the current sound device: %d.', nChannels, devNrChannels);  
    end  
else  
    % Verify the single device can handle the requested operation  
    if ~isOutput  
        if soundDevs(1).NrInputChannels < 1  
            error('Failed to detect any audio recording device! Please make sure you have at least one microphone connected.');  
        end   
    end   
end  

end  % End of function  