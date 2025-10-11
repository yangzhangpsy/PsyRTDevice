function  [fs, shiftTime]= estFsAndDelay()

devThreshold   = 0.03;
onsetThreshold = 0.03;
highpassCutoff = 50;

roughDur = afterStopSignTime - audioStartTimeEnd;
roughFs  = size(recordedAudio, 2)/roughDur;


fs = soundDevs.fs;


if abs(fs - roughFs)/fs > devThreshold
	fs = roughFs;
	fprintf('calculated fs is diff from the dev fs more than %6.2f%\n',devThreshold*100);
end 


% Apply high-pass filtering if required  
if highpassCutoff > 0
    fprintf('4th-order high-pass filter applied (cutoff: %5.2f Hz)\n', highpassCutoff);
    [b, a] = butter(2, highpassCutoff / (fs / 2), 'high'); % 2nd-order Butterworth filter  
    filteredData = filtfilt(b, a, recordedAudio); % Zero-phase digital filtering  
end 


% get epoch duration
epoch1Dur = round((marker1Time - audioStartTime + 0.2)*fs);

epoch2Dur = round((afterStopSignTime - marker2Time + 0.3)*fs);


% get epoch data
epoch1 = filteredData(1:epoch1Dur);
epoch2 = filteredData(size(filteredData,2)-epoch2Dur:end);

boolBins1 = abs(epoch1) > onsetThreshold*max(abs(epoch1));
onsetBin1 = find(boolBins1,1,'first');

boolBins2 = abs(epoch2) > onsetThreshold*max(abs(epoch2));
onsetBin2 = find(boolBins2,1,'first');
onsetBin2 = onsetBin2 + size(filteredData,2)-epoch2Dur - 1;


markerFs = (onsetBin2 - onsetBin1)/(marker2Time - marker1Time);


if abs(fs - markerFs)/fs > devThreshold
	fs = markerFs;
	fprintf('calculated fs based on sound markers is diff from the dev fs more than %6.2f%\n',devThreshold*100);
else
	fs = soundDevs.fs;
end  


shiftBins = onsetBin1 - round((marker1Time - audioStartTime)*fs);

shiftBins2 = onsetBin2 - round((marker2Time - audioStartTime)*fs);

shiftTime = shiftBins/fs;

shiftTime2 = shiftBins2/fs;









