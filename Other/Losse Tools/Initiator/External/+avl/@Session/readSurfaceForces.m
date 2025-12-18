function result = readSurfaceForces(~, dataString)

% look for table header
resultTable = regexp(dataString, 'n\s+Area\s+CL.*(?=Surface Forces)', 'match', 'once');

% get lines and remove empty lines
lines = splitlines(resultTable);
isEmpty = cellfun(@(s) isempty(strtrim(s)), lines);
lines = lines(~isEmpty);

% split for double spaces, since header names could include single spaces
header = strsplit(lines{1}, '  ');
isEmpty = cellfun(@(s) isempty(s), header);
header = cellfun(@(s) avl.Session.validFieldname(s), header(~isEmpty), 'UniformOutput', false);

% filter out non-numeric data (for example rows of "--------")
dataLines = lines(2:end);
isNumeric = cellfun(@(s) any(isstrprop(s, 'digit')), dataLines);
dataLines = dataLines(isNumeric);

result = struct;

for lIdx = 1:length(dataLines)
    name = strjoin(regexp(dataLines{lIdx}, '(?!(\s|\d))\w+','match'));
    
    % remove YDUP
    if contains(name, 'YDUP')
        name = strrep(name, 'YDUP', '');
    end
    
    name = avl.Session.validFieldname(name);
    
    if ~isfield(result, name)
        for fIdx = 1:length(header)
            result.(name).(header{fIdx}) = 0;
        end
    end
    
    data = sscanf(dataLines{lIdx}, '%g');
    
    for fIdx = 1:length(header)
    	result.(name).(header{fIdx}) = result.(name).(header{fIdx}) + data(fIdx);
    end
    
end

end