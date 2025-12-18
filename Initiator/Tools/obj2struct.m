% Converts an object and all of its properties to structs
function [S] = obj2struct(o,varargin)

warning('off','all');

% max recursion depth
if nargin <= 1
    N = 100;
else
    N = varargin{1};
end

% current recursion depth
if nargin <= 2
    n = 1;
else
    n = varargin{2};
end

S = struct(o);
fields = fieldnames(S);

if n >= N
    warning('on','all');
    warning('Recursion limit reached');
    warning('off','all');
    return;
end

% array of structs
if sum(size(S)-1) > 0
    S = arrayfun(@(x)obj2struct(x,N,n+1),S);     
    return;
end

% single struct
for i=1:length(fields)
    if strcmpi(fields{i},'autoListeners__')
        S = rmfield(S,fields{i});
    elseif isobject(S.(fields{i}))
        if isa(S.(fields{i}),'InitiatorController')
            S = rmfield(S,fields{i});    
        elseif iscell(S.(fields{i}))
            S.(fields{i}) = cellfun(@(x)obj2struct(x,N,n+1),S.(fields{i}));
        else
            S.(fields{i}) = arrayfun(@(x)obj2struct(x,N,n+1),S.(fields{i}));
        end
    elseif isstruct(S.(fields{i}))
        S.(fields{i}) = obj2struct(S.(fields{i}),N,n+1);          
    end
end

warning('on','all');

end