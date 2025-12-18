function [result] = getReferenceEngine2(obj,var1,var2,num,Order)
% Gets reference value for 'var1' based on trend of 'var2' at value 'num'.
% Filters NaN entries automatically.
%
% Jelle Boersma 2015

% Order of polynomial fit (integer)
if ~exist('Order','var')
    Order = 1;
elseif ~(Order==1 || Order==2)
    warning('Order of fit should be 1 or 2. Assuming 1.')
    Order = 1;
end

% Get data from database
if ~obj.Completed
    obj.run;
end
Yall = arrayfun(@(x) x.(var1), obj.EngineData);
Xall = arrayfun(@(x) x.(var2), obj.EngineData);

% List engines that have no NaNs in either variable
not_nan = ~(isnan(Yall) | isnan(Xall));
Y = Yall(not_nan);
X = Xall(not_nan);

% Compute offset from required number
offset = abs(X-num);
width = max(X)-min(X);

% Normalize offset
d = offset/width;

% Weights based on offset
weights = 1-d/max(d);
weights(isnan(weights))=1; % in case one element had offset=0

% % Generate vector of indices linking to the order from small to large
% [~,order] = sort(offset);
% 
% % Weighting factors (1 to 0) for closest to furthest data point
% weights = linspace(0,1,length(X)).^2;
% weights = weights(order);

% Get reference value from fit
ft = fit(X,Y,['poly' num2str(Order)],'weights',weights);
result = ft(num);

end