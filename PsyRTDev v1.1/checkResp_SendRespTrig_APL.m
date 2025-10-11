function [isTerminateStimEvent, secs, nextEvFlipReqTime] = checkResp_SendRespTrig_APL(cDur, nextEvFlipReqTime, isOneTimeCheck)
global abortKeyCode beChkedRespDevs

isTerminateStimEvent = false;
secs                 = GetSecs; 

allTypeIndex = [beChkedRespDevs(:).type;beChkedRespDevs(:).index]';
uniqueDevs   = unique(allTypeIndex,'rows');

if ~isempty(beChkedRespDevs) && any([beChkedRespDevs(:).checkStatus])
	while secs < nextEvFlipReqTime && any([beChkedRespDevs(:).checkStatus])
		% Loop across each unique resp dev: 
		for iUniDev = 1:size(uniqueDevs,1)
			cRespDevsIdx = find(ismember(allTypeIndex,uniqueDevs(iUniDev,:),'rows'));

			if any([beChkedRespDevs(cRespDevsIdx).checkStatus])
				[secs,keyCode,fEventOr1stRelease] = responseCheck_APL(uniqueDevs(iUniDev,1),uniqueDevs(iUniDev,2),beChkedRespDevs(cRespDevsIdx(1)).isQueue);

				% check aborted key
				if numel(keyCode) >= abortKeyCode
					isAbortKey_APL = keyCode(abortKeyCode);
				else
					 [~, ~, keyCodeAbort] = KbCheck(-1);
					isAbortKey_APL = keyCodeAbort(abortKeyCode);
				end 

				if isAbortKey_APL
					error('The program was aborted ...!');
				end

				for iRespDev = cRespDevsIdx'
					% if RT window is not negative and cTime is out of RT Window
					if beChkedRespDevs(iRespDev).rtWindow > 0 && (secs - beChkedRespDevs(iRespDev).eData.onsetTime) > beChkedRespDevs(iRespDev).rtWindow
						beChkedRespDevs(iRespDev).checkStatus = 0; % 0, 1, 2 for off, press check and release check, respectively
						continue;
					end 

					if beChkedRespDevs(iRespDev).checkStatus == 1
						if beChkedRespDevs(iRespDev).isQueue
							% excluded the key presses before the onset time of the current event
							cValidRespKeys = keyCode(beChkedRespDevs(iRespDev).allowAble)> beChkedRespDevs(iRespDev).eData.onsetTime;
						else
							cValidRespKeys = ~~keyCode(beChkedRespDevs(iRespDev).allowAble);
						end 

						if any(cValidRespKeys)
							if beChkedRespDevs(iRespDev).isQueue
								beChkedRespDevs(iRespDev).eData.respOnsetTime = min(keyCode(beChkedRespDevs(iRespDev).allowAble(cValidRespKeys))); % only the first key are valid 
							else
								if beChkedRespDevs(iRespDev).respCodeDevType == 82 % Eyelink eye action
									beChkedRespDevs(iRespDev).eData.respOnsetTime = fEventOr1stRelease.time;
								else
									beChkedRespDevs(iRespDev).eData.respOnsetTime = secs;
								end 
							end 
							

							beChkedRespDevs(iRespDev).eData.resp = intersect(find(keyCode),beChkedRespDevs(iRespDev).allowAble(cValidRespKeys));

							beChkedRespDevs(iRespDev).eData.rt = beChkedRespDevs(iRespDev).eData.respOnsetTime - beChkedRespDevs(iRespDev).eData.onsetTime; 
							if beChkedRespDevs(iRespDev).respCodeDevType == 82 % 82 is Eyelink eye action
								beChkedRespDevs(iRespDev).eData.acc = all(ismember(beChkedRespDevs(iRespDev).eData.resp, beChkedRespDevs(iRespDev).corResp)) && isEyeActionInROIs_APL(fEventOr1stRelease, beChkedRespDevs(iRespDev));
							else 
								beChkedRespDevs(iRespDev).eData.acc = all(ismember(beChkedRespDevs(iRespDev).eData.resp, beChkedRespDevs(iRespDev).corResp));
							end 

							% change the checkStatus
							switch beChkedRespDevs(iRespDev).endAction
								case 2
									% end action: terminate till release
									beChkedRespDevs(iRespDev).checkStatus = 2;

									if beChkedRespDevs(iRespDev).isQueue
										if any(fEventOr1stRelease(beChkedRespDevs(iRespDev).eData.resp))
											beChkedRespDevs(iRespDev).checkStatus = 0;
											isTerminateStimEvent                  = true; % will break out the while Loop soon
										end
									end
								case 1
									% end action: terminate
									beChkedRespDevs(iRespDev).checkStatus = 0;
									isTerminateStimEvent                  = true; % will break out the while Loop soon
								case 0
									% end action: none
									beChkedRespDevs(iRespDev).checkStatus = 0;
								otherwise
									error('End action type should be of [0 1 2]!');
							end%switch 
							 
						end % if there was a response

						% check key release 
					elseif beChkedRespDevs(iRespDev).checkStatus == 2
						if beChkedRespDevs(iRespDev).isQueue
							if any(fEventOr1stRelease(beChkedRespDevs(iRespDev).eData.resp))
								beChkedRespDevs(iRespDev).checkStatus = 0;
								isTerminateStimEvent                  = true; % will break out the while Loop soon
							end
						else
							if any(~keyCode(beChkedRespDevs(iRespDev).eData.resp))
								beChkedRespDevs(iRespDev).checkStatus = 0;
								isTerminateStimEvent                  = true; % will break out the while Loop soon
							end 
						end 
						

					end % if the check switch is on
				end % for iRespDev
			end % if any([beChkedRespDevs(cRespDevsIdx).checkStatus])
		end % iUnique Dev

		% after checking all respDev, break out the respCheck while Loop
		if isTerminateStimEvent 
			nextEvFlipReqTime = 0;
			break; 
		end 

		if isOneTimeCheck 
			break; 
		end 

		WaitSecs(0.001); % to give the cpu a little bit break
	end % while

	% remove no need to be checked respDevs
	beChkedRespDevs(~[beChkedRespDevs(:).checkStatus]) = [];

	% when no resp && cDur is reached
	if numel(beChkedRespDevs) > 0 && GetSecs >= nextEvFlipReqTime
		% for resp dev that have rtWindow == 'same as duration' (no need to be checked anymore)
		cEndDevsIdx  = [beChkedRespDevs(:).rtWindow] == -1;

		% update acc info for each noRespDevs
		for iRespDev = find(cEndDevsIdx)
			if isempty(beChkedRespDevs(iRespDev).corResp)
				beChkedRespDevs(iRespDev).eData.acc = 1;
			end 
		end % for 

		% remove no need to be checked Devs
		beChkedRespDevs(cEndDevsIdx) = []; 
	end % if 

else
	detectAbortKey_APL(abortKeyCode);
end % if 

end %  end of subfun 6