function options = ProcessArguments(varargin)
%PROCESSARGUMENTS Processes varargin and creates options struct
% Syntax: options = ProcessArguments(varargin{:})
% To merge options, use options = ProcessArguments(options, varargin{:})

% check for no options
if nargin == 0
    options = struct;
    return
end

% extract optional options struct
if isstruct(varargin{1})
    options = varargin{1};
    argList = varargin(2:end);
else
    options = struct;
    argList = varargin;
end

% process input
if mod(numel(argList), 2) ~= 0
    error('Invalid number of arguments.');
end

fields = fieldnames(options);
for idx = 1:2:numel(argList)
    key = argList{idx};
    value = argList{idx+1};
    fIdx = strcmpi(key, fields); % check for exiting key for case-insensitivity
    if any(fIdx)
        if isstruct(options.(fields{fIdx})) && isstruct(value)
            options.(fields{fIdx}) = I3.MergeStructs(options.(fields{fIdx}), value);
        else
            options.(fields{fIdx}) = value;
        end
    else
        options.(key) = value;
    end
end

end
