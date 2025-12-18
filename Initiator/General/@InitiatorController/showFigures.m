function showFigures(numbers)
% Turns visibilities of all existing figures to 'on' if no input is given,
% else shows only those figures listed in the array 'numbers'.

list = get(0,'Children');

if nargin==0
    for i = 1:length(list)
        list(i).Visible = 'on';
    end
else
    for i = 1:length(list)
        if ismember(list(i).Number,numbers)
            list(i).Visible = 'on';
        end
    end
end

end