function [K1A] = ESDU76015F3A(obj,AR,lambda,Lambda05)
%% Input processing
samplesize = 100;
path = cd;
csvdata = fullfile('External','ESDU76015','Data');
csvpath = fullfile(path,csvdata);

in.Fig3.A = AR*tand(Lambda05);
in.Fig3.L = lambda;

% Check values
if in.Fig3.A > 8 || in.Fig3.A < 0
    warning('Value of AR*tan(Lambda 0.5c) exceeds carpet plot')%almost never happens, but check anyway!
end
%% Data
% Initialize variables.
% Lines of constant Beta*AR (varying from 4 to 10)
F31Avec = 0:2:8;
% Format for each line of text:
formatSpec = '%f%f%[^\n\r]';
delimiter = '\t';
% Cycle through csv data
for i = 1:length(F31Avec)
    filename = horzcat('Fig31A',num2str(F31Avec(i)));
    filename = fullfile(csvpath,horzcat(filename,'.csv'));
    % Open the text file.
    fileID = fopen(filename,'r');
    % Read columns of data according to the format.
    dataArray = textscan(fileID, formatSpec, 'Delimiter', delimiter, 'TextType', 'string',  'ReturnOnError', false);
    fclose(fileID);
    % Allocate imported array to column variable names
    F31Ain{i} = [dataArray{:, 1},dataArray{:, 2}];
    
    % Extend sample points for smooth splines and root-finding later
    x = linspace(min(dataArray{:,1}),max(dataArray{:,1}),samplesize);
    y = spline(dataArray{:,1},dataArray{:,2},x);
    F31A{i} = [x', y'];
end
clear dataArray fileID filename 

% Lines of constant lambda (taper) varying from 0 to 1 in quarter increments
F31Lvec = 0:0.25:1;
% Format for each line of text:
formatSpec = '%f%f%[^\n\r]';
delimiter = '\t';
% Cycle through csv data
for i = 1:length(F31Lvec)
    filename = horzcat('Fig31L',num2str(F31Lvec(i)*1e2,'%03.0f'));
    filename = fullfile(csvpath,horzcat(filename,'.csv'));
    % Open the text file.
    fileID = fopen(filename,'r');
    % Read columns of data according to the format.
    dataArray = textscan(fileID, formatSpec, 'Delimiter', delimiter, 'TextType', 'string',  'ReturnOnError', false);
    fclose(fileID);
    % Allocate imported array to column variable names
    F31Lin{i} = [dataArray{:, 1},dataArray{:, 2}];
    % Create polynomial fit in the (scattered) data using LS
    p = polyfit(dataArray{:,1},dataArray{:,2},3);
    x = linspace(min(dataArray{:,1}),max(dataArray{:,1}),samplesize);
    y = polyval(p,x);
    F31L{i} = [x', y'];
end
clear dataArray fileID filename 

% Find closest match in A-vector and L-vector
[~, idxA1] = min(abs(F31Avec - in.Fig3.A));
[~, idxL1] = min(abs(F31Lvec - in.Fig3.L));

% Data-set collection for A-lines
% Temporary reduced vector
F31Atmp        = F31Avec;
F31Atmp(idxA1) = Inf; % take out the previous match by setting to inf
[~, idxA2] = min(abs(F31Atmp - in.Fig3.A));
% Two lines will be used for determining K2 in the carpet plot
Adata31{1} = F31A{idxA1};
Adata31{2} = F31A{idxA2};
% And for L-lines
% Temporary reduced vector
F31Ltmp        = F31Lvec;
F31Ltmp(idxL1) = Inf; % take out the previous match by setting to inf
[~, idxL2] = min(abs(F31Ltmp - in.Fig3.L));
% Two lines will be used for determining K2 in the carpet plot
Ldata31{1} = F31L{idxL1};
Ldata31{2} = F31L{idxL2};
%%
% Determine the four closest intersections for the interpolation later
% Pre-allocation
diff = zeros(samplesize);
refpointsF31 = zeros(4,2);
% Cycle both closest lines
for i = 1:length(Adata31)
for j = 1:length(Ldata31)  
    % Set an output integer
    if isequal(i,2)
        z =  i+j;
    else 
        z = ceil((i+j)/2);
    end
    A = Adata31{i};
    L = Ldata31{j};
    % Iterate all points to determine the closest match using least-squares
    for p = 1:length(A)
        for q = 1:length(L) 
            diff(p,q) = sqrt((A(p,1)-L(q,1))^2 + (A(p,2)-L(q,2))^2);
        end
    end
    % Index of minimum value
    [~,ind] = min(diff(:));
    % Convert back to a row number to be used in the N-vector
    [Arow, ~] = ind2sub(size(diff),ind);
    refpointsF31(z,:)   = A(Arow,:);
end
end


% Interpolate to determine the values 
Aref = [F31Avec(idxA1);F31Avec(idxA2)];
Lref = [F31Lvec(idxL1);F31Lvec(idxL2)];
dA   = abs(Aref - in.Fig3.A);
dL   = abs(Lref - in.Fig3.L);

% Intersect lines of constant A to interpolate L
AP31(1,1) = sum(refpointsF31(1:2,1).*flip(dL))/sum(dL);
AP31(1,2) = interp1(refpointsF31(1:2,1), refpointsF31(1:2,2), AP31(1,1));
AP31(2,1) = sum(refpointsF31(3:4,1).*flip(dL))/sum(dL);
AP31(2,2) = interp1(refpointsF31(3:4,1), refpointsF31(3:4,2), AP31(2,1));
% Same, now for constant L to define A
LP31(1,1) = sum(refpointsF31([1;3],1).*flip(dA))/sum(dA);
LP31(1,2) = interp1(refpointsF31([1;3],1), refpointsF31([1;3],2), LP31(1,1));
LP31(2,1) = sum(refpointsF31([2;4],1).*flip(dA))/sum(dA);
LP31(2,2) = interp1(refpointsF31([2;4],1), refpointsF31([2;4],2), LP31(2,1));

% Combine to find intersection = final value in carpet plot
% Differences in X (1) and Y (2) directions for both A and L
DA(1) = (AP31(2,1) - AP31(1,1));
DA(2) = (AP31(2,2) - AP31(1,2));
DL(1) = (LP31(2,1) - LP31(1,1));
DL(2) = (LP31(2,2) - LP31(1,2));
% Slopes for the lines
slope(1)  = DA(2)/DA(1);
slope(2)  = DL(2)/DL(1);

% Determine the equations and intersection point of linear line segments
eqdata(1) = AP31(1,2) - slope(1)*AP31(1,1);
eqdata(2) = LP31(1,2) - slope(2)*LP31(1,1);
F31point(1) = (eqdata(2)-eqdata(1))/(slope(1)-slope(2));
F31point(2) = slope(1)*F31point(1) + eqdata(1);
% Constant K1A is the output of Figure 3-1
K1A         = F31point(2);

% %% Figure 3-1
% % Creation of figure window with properties 
% Fig3 = figure();
% set(Fig3,'Name','ESDU 76015 FIG-3A','Color',[0.8510 0.9961 0.9961]);
% % Determines constant K1_1. Plot present to verify correctness of the interpolation
% % Preliminaries (bounds of the plot and names for the text labels)
% pbound = [0,1,-0.04,0.06];
% f1A = @(x) sprintf('   %-.0f',x);
% f1L = @(x) sprintf('   %-.2f',x);
% Acell = cellfun(f1A, num2cell(F31Avec), 'UniformOutput', false);
% Lcell = cellfun(f1L, num2cell(F31Lvec), 'UniformOutput', false);
% hold on
% % Plot the lines of constant AR*tan(Lambda0.5)
% for i = 1:length(F31A)
%     pdata1 = F31A{i};
%     plot(pdata1(:,1),pdata1(:,2),'--r')
%     % Optional: show the original data points as imported
%      % pdata2 = F4Bin{i};
%      % plot(pdata2(:,1),pdata2(:,2),'.','Color',[0.6 0.6 0.6])
%     text(pdata1(1,1),pdata1(1,2)+5e-3,Acell{i},'HorizontalAlignment','right');
% end
% 
% % Plot the lines of constant lambda (taper)
% for i = 1:length(F31L)
%     % This plot is the polynomial created at the start
%     pdata1 = F31L{i};
%     plot(pdata1(:,1),pdata1(:,2),'-k')
%     % Optional: show the original data points as imported
%      % pdata2 = F4Ain{i};
%      % plot(pdata2(:,1),pdata2(:,2),'.','Color',[0.6 0.6 0.6])
%     text(pdata1(end,1),pdata1(end,2),Lcell{i},'HorizontalAlignment','left');
% end
% % Reference points are used for the initial linear interpolation
% % for i = 1:length(refpointsF31)
% %     plot(refpointsF31(i,1),refpointsF31(i,2),'ob');
% % end
% % These lines show the active data to be used by the interpolation for F
% % for i = 1:length(Adata31)
% %     plot(Adata31{i}(:,1),Adata31{i}(:,2),'-b');
% %     plot(Ldata31{i}(:,1),Ldata31{i}(:,2),'-b');
% % end
% 
% % Where AP31 and BP are the lines showing the final point of interest (intersection)
% plot(AP31(:,1),AP31(:,2),':k')
% plot(LP31(:,1),LP31(:,2),':k')
% % Finally, the point of interest
% plot(F31point(1),F31point(2),'*r','MarkerSize',8)
% % Finalization
% text(0.25,max(pbound(3:4))*0.6,'$A \tan{\Lambda_{0.5}}$','Interpreter','LaTex','Fontsize',12,'HorizontalAlignment','right');
% text(max(pbound(1:2))*0.85,0.02,'$\lambda$','Interpreter','LaTex','Fontsize',12,'HorizontalAlignment','right');
% labelF31 = text(0.16,-0.035,'$a.  \frac{d}{b} = 0.08$','Interpreter','LaTex');
% set(labelF31,'Fontsize',10,'HorizontalAlignment','right','EdgeColor','k','BackgroundColor','w');
% % Set grid and scale, disable x-axis ticker and set the label for F
% grid minor, axis(pbound)
% set(gca,'XTick',[],'Color',[0.8510 0.9961 0.9961])
% ylabel('$K_1$','Interpreter','LaTex');
end