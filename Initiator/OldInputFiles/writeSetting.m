function flagged = writeSetting(fileHandle,settingPath,value,name)
% Writing function for a TIXI field
flagged = false;

% STRUCT
if isstruct(value)
%     FN = fieldnames(value);
%     for i = 1:length(FN)
%         tixiCreateElement(fileHandle,settingPath,FN{i});
%         writeSetting(fileHandle,[settingPath '/' FN{i}],value.(FN{i}))
%     end
    fprintf(['Settings cant be structs themselves! Change setting <' name '> to a separate setting.\n'])
    flagged = true;
% LOGICAL
elseif islogical(value)
    tixiAddBooleanElement(fileHandle,settingPath,'value',value);
% STRING
elseif ischar(value)
    tixiAddTextElement(fileHandle,settingPath,'value',value);
% VECTOR
elseif length(value) > 1;
    if iscell(value)
        value = cell2mat(value);
    end
    tixiAddFloatVector(fileHandle,settingPath,'value',value,'%g');
% CONSTANT
else
   tixiAddTextElement(fileHandle,settingPath,'value',num2str(value));
end

end
