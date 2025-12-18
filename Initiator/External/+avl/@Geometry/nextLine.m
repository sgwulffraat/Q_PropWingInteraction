function el = nextLine(varargin)
persistent data

split = true;
for i = 1:nargin
    if islogical(varargin{i}) && length(varargin{i}) == 1
        split = varargin{i};
    else
        data = varargin{i};
    end
end

if isempty(data)
    el = [];
    return
end

str = char(data(1));
data(1) = [];

if split
    str = strsplit(str);
    % get rid of empty cells
    n = length(str);
    mask = true(1, n);
    for i = 1:n
        if isempty(str{i})
            mask(i) = false;
        end
    end
    str = str(mask);
    if iscell(str) && length(str) == 1
        str = str{1};
    end
end

el = str2double(str);
if any(isnan(el))
    el = str;
end
end