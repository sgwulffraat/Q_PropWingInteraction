function [selection] = simplestHLD(alldevices,Swf_Smax)
	
	fields = fieldnames(alldevices);  
    maxval = 0;
    selected = 0;
    
    for i = 1:numel(fields)
        if max(alldevices.(fields{i}).Swf_S.Land, alldevices.(fields{i}).Swf_S.Takeoff) <= Swf_Smax
            if max(alldevices.(fields{i}).Swf_S.Land, alldevices.(fields{i}).Swf_S.Takeoff) > maxval
                [maxval, idx] = max([alldevices.(fields{i}).Swf_S.Land alldevices.(fields{i}).Swf_S.Takeoff]);
                selected = i;
            else
                continue;
            end
        else
            continue;
        end
    end
    if selected >0
        selection = alldevices.(fields{selected});
        if idx == 1
            selection.critical = 'Land';
        else
            selection.critical = 'Takeoff';
        end
        selection.device = (fields{selected});
    else
        %else return most complex
        selection = alldevices.(fields{end});
        selection.critical = 'Land';
        warning('No suitable HLD; consider changing inputs');
    end
end