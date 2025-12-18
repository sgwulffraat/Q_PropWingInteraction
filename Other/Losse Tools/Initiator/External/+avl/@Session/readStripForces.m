function result = readStripForces(~, dataString)

result = struct;

surfaceIdx = [strfind(dataString, 'Surface #')-1 length(dataString)];

for sIdx = 1:length(surfaceIdx)-1
    surfString = dataString(surfaceIdx(sIdx):surfaceIdx(sIdx+1));
    
    lines = splitlines(surfString);
    name = strtrim(regexp(lines{1}, '(?<=Surface\s+\#\s*\d+\s+).*', 'match', 'once'));
    
    % check for YDUP
    if contains(name, '(YDUP)')
        continue
    end
    
    name = avl.Session.validFieldname(name);
    
    lines = regexp(surfString, '(?<=Strip Forces.*\n).*','match', 'once');
    lines = splitlines(lines);
    isEmpty = cellfun(@(s) isempty(strtrim(s)), lines);
    lines = lines(~isEmpty);
    
    header = strsplit(lines{1}, '  ');
    isEmpty = cellfun(@(s) isempty(s), header);
    header = cellfun(@(s) avl.Session.validFieldname(s), header(~isEmpty), 'UniformOutput', false);
    
    % omit last column since it often contains incomplete data
    header = header(1:end-1);
    
    dataLines = lines(2:end);
    isNumeric = cellfun(@(s) any(isstrprop(s, 'digit')), dataLines);
    dataLines = dataLines(isNumeric);
    
    data = zeros(length(dataLines), length(header));
    
    for lIdx = 1:length(dataLines)
        line = sscanf(dataLines{lIdx}, '%g')';
        line = line(1:12);
        data(lIdx,:) = line;
    end
    
    result.(name) = mat2dataset(data, 'VarNames', header);
end