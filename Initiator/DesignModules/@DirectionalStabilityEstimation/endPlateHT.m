function [KVHah0] = endPlateHT(obj,Sh,Sv,zh,bv)
% Effect of stabiliser-to-fin area ratio S_H/S_V on 
% stabilizer endplate effect on fin lift gradient.
% From Obert: Static Directional Stability and Control of Transport Aircraft

% Sh = horizontal tail area
% Sv = vertical tail area
% zh = z position of horizontal tail
% bv = vertical tail span

zhbv = zh/bv;
ShSv = Sh/Sv;

%% Influence of HT and VT relative vertical position and VT sweep
% Kvh_span is evaluated for a ShSv ratio of 1.33 at first. This is compensated for by
% using another figure.

% Fit from Obert I-41, I-42 and I-45.
% All graphs are valid for -0.2 <= zhbv <= 1, zh/bv is by definition always lower than 1
Kvh_span133 = 0.5035*zhbv.^3 + 0.4732*zhbv.^2 - 0.6755*zhbv + 1.0927;

% Compensate for different ShSv ratio, from Obert I-43, bottom.
% The value in figure I-43 is the factor (Kvh_span-1)/(Kvh_span1.33-1)
load('Kvh_ratio.mat')
Kvh_factor = interp1(ShSv_figure,Kvh_ratio,ShSv,'linear','extrap');
Kvh_span = (Kvh_span133-1)*Kvh_factor+1;

%% Influence of HT and VT relative areas from I-43 top
% The graph is for a quarter chord sweep of 0 degrees.

load('Kvh_HT_Fit.mat');

% The figure only handles values of zhbv from 0 to 0.95.
zhbv = max(min(zhbv,0.95),0);
% For 0 deg sweep
Kvh_area = Kvh.Fit(ShSv,zhbv);


%% Multiply both effects

KVHah0 = Kvh_span * Kvh_area;

%% Old stuff

% if sweep < 45
%     if zhbv < 0.85
%         if ShSv < 1.5
%             K1 = -0.05*ShSv.^2 + 0.147*ShSv + 1.001;	% graph for zhbv = 0
%             K2 = -0.075*ShSv.^2 + 0.2135*ShSv + 1.0018;	% graph for zhbv = 0.85
%             KVHh = interp1([0 0.85],[K1 K2],zhbv);
%         else
%             K1 = 1.11;
%             K2 = 1.155;
%             KVHh = interp1([0 0.85],[K1 K2],zhbv);
%         end
%     elseif zhbv >= 0.85 && zhbv < 0.95
%         if ShSv < 1.5
%             K1 = -0.075*ShSv.^2 + 0.2135*ShSv + 1.0018;	% graph for zhbv = 0.85
%             K2 = -0.1*ShSv.^2 + 0.29*ShSv + 1;          % graph for zhbv = 0.95
%             KVHh = interp1([0.85 0.95],[K1 K2],zhbv);
%         else
%             K1 = 1.155;
%             K2 = 1.21;
%             KVHh = interp1([0.85 0.95],[K1 K2],zhbv);
%         end
%     else
%         if ShSv < 1.5
%             KVHh = -0.1*ShSv.^2 + 0.29*ShSv + 1;  % graph for zhbv = 0.95
%         else
%             KVHh = 1.21;
%         end
%     end
%     KoverK = 0.1733*ShSv.^3 - 0.8514*ShSv.^2 + 1.5795*ShSv + 0.0023;    % graph for sweep is 45 degrees
%     KVHah1 = KVH*KVHh;
%     KVHah2 = KoverK*(KVH-1)+1;
%     KVHah0 = interp1([0 45],[KVHah1 KVHah2],sweep,'linear','extrap');
% else
%     KoverK = 0.1733*ShSv.^3 - 0.8514*ShSv.^2 + 1.5795*ShSv + 0.0023;    % graph for sweep is 45 degrees
%     KVHah0 = KoverK*(KVH-1)+1;
% end

end