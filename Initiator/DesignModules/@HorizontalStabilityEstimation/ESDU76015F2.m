function [G] = ESDU76015F2(obj,Beta,d,cr)
%% Input processing
samplesize = 100;
in.Fig2.X = Beta*(d/cr);

% Check values
if in.Fig2.X > 1.6 || in.Fig2.X < 0.2
    warning('Value of Beta*(d/cr) exceeds carpet plot')
    if in.Fig2.X > 1.6
        G = 0.69;
        return
    end
end

%% Data
% X-axis: Beta*(d/c_r)
% Y-axis: G
F2dataX = [0.2005,0.2236,0.3108,0.3790,0.4462,0.5165,0.6005,0.7055,0.7990,0.8388,0.9018,0.9743,1.0394,1.1223,1.1990,1.2976,1.3995,1.4793,1.5391,1.6000];
F2dataY = [1.4198,1.3987,1.3197,1.2586,1.2006,1.1416,1.0763,1.0015,0.9393,0.9119,0.8750,0.8381,0.8097,0.7760,0.7486,0.7201,0.6990,0.6917,0.6906,0.6896];
% Extend sample points for smooth splines and root-finding later
F2newX  = linspace(min(F2dataX),max(F2dataX),samplesize);
% Create spline matrices
F2newY  = spline(F2dataX,F2dataY,F2newX);
% Find input value closest match in newX vector
[~, idx2] = min(abs(F2newX - in.Fig2.X));
% Output the value for the constant G
G = F2newY(idx2);

% %% Plot Figure
% % Creation of figure window with properties 
% Fig2 = figure();
% set(Fig2,'Name','ESDU 76015 FIG-2','Color',[0.8510 0.9961 0.9961]);
% hold on
% % Plot the data line
% plot(F2newX,F2newY,'-k')
% % Plot the point of interest
% plot(in.Fig2.X,G,'*r','MarkerSize',8)
% % Set grid and axis limits
% grid minor, axis([0,1.6,0.6,1.6])
% % Set the labels
% xlabel('$\frac{\beta d}{c_{r}}$','Interpreter','LaTex');
% ylabel('$G$','Interpreter','LaTex');
% set(gca,'Color',[0.8510 0.9961 0.9961])
end