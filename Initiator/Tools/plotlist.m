function plotlist(list,symbols,color)
if nargin == 1
    symbols = '-';
end

x = list(:,1);
y = list(:,2);
if size(list,2)==2
    plot(x,y,symbols)
elseif size(list,2)==3
    z = list(:,3);
    if nargin < 3
        plot3(x,y,z,symbols)
    else
        plot3(x,y,z,symbols,'Color',color)
    end
end
    
end