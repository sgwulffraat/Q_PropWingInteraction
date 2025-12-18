function outString = splitString(inString)
%SPLITSTRING Splits Camelcase string

if ~ischar(inString)
    outString = inString;
    return
end

idx = regexp(inString,'(?<=[a-z])[A-Z]');

if isempty(idx)
    outString = inString;
    return
end

stringParts = cell(1,length(idx)+1);
stringParts{1} = inString(1:idx(1)-1);
for i = 1:length(idx)-1
    stringParts{i+1} = inString(idx(i):idx(i+1)-1);
end
stringParts{end} = inString(idx(end):end);

matlabVersion = ver('MATLAB');

if str2double(matlabVersion.Version) >= 8.1
    outString = strjoin(stringParts,' ');
else
    outString = strjoin2(stringParts,' ');
end

end

