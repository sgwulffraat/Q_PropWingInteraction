function [K1C] = ESDU76015F3C(obj,AR,lambda,Lambda05)
%% Input processing
samplesize = 100;
path = cd;
csvdata = fullfile('External','ESDU76015','Data');
csvpath = fullfile(path,csvdata);

in.Fig3.A = AR*tand(Lambda05);
in.Fig3.L = lambda;

% Check values
if in.Fig3.A > 8 || in.Fig3.A < 0
    warning('Value of AR*tan(Lambda 0.5c) exceeds carpet plot')
end
%% Data
% Initialize variables.
% Lines of constant Beta*AR (varying from 0 to 8 in steps of 1)
F33Avec = 0:1:8;
% Format for each line of text:
formatSpec = '%f%f%[^\n\r]';
delimiter = '\t';
% Cycle through csv data
for i = 1:length(F33Avec)
    filename = horzcat('Fig33A',num2str(F33Avec(i)));
    filename = fullfile(csvpath,horzcat(filename,'.csv'));
    % Open the text file.
    fileID = fopen(filename,'r');
    % Read columns of data according to the format.
    dataArray = textscan(fileID, formatSpec, 'Delimiter', delimiter, 'TextType', 'string',  'ReturnOnError', false);
    fclose(fileID);
    % Allocate imported array to column variable names
    F33Ain{i} = [dataArray{:, 1},dataArray{:, 2}];
    
    % Extend sample points for smooth splines and root-finding later
    x = linspace(min(dataArray{:,1}),max(dataArray{:,1}),samplesize);
    y = spline(dataArray{:,1},dataArray{:,2},x);
    F33A{i} = [x', y'];
end
clear dataArray fileID filename 

% Lines of constant lambda (taper) varying from 0 to 1 in quarter increments
F33Lvec = 0:0.25:1;
% Format for each line of text:
formatSpec = '%f%f%[^\n\r]';
delimiter = '\t';
% Cycle through csv data
for i = 1:length(F33Lvec)
    filename = horzcat('Fig33L',num2str(F33Lvec(i)*1e2,'%03.0f'));
    filename = fullfile(csvpath,horzcat(filename,'.csv'));
    % Open the text file.
    fileID = fopen(filename,'r');
    % Read columns of data according to the format.
    dataArray = textscan(fileID, formatSpec, 'Delimiter', delimiter, 'TextType', 'string',  'ReturnOnError', false);
    fclose(fileID);
    % Allocate imported array to column variable names
    F33Lin{i} = [dataArray{:, 1},dataArray{:, 2}];
    % Create polynomial fit in the (scattered) data using LS
    p = polyfit(dataArray{:,1},dataArray{:,2},3);
    x = linspace(min(dataArray{:,1}),max(dataArray{:,1}),samplesize);
    y = polyval(p,x);
    F33L{i} = [x', y'];
end
clear dataArray fileID filename 

% Find closest match in A-vector and L-vector
[~, idxA1] = min(abs(F33Avec - in.Fig3.A));
[~, idxL1] = min(abs(F33Lvec - in.Fig3.L));

% Data-set collection for A-lines
% Temporary reduced vector
F33Atmp        = F33Avec;
F33Atmp(idxA1) = Inf; % take out the previous match by setting to inf
[~, idxA2] = min(abs(F33Atmp - in.Fig3.A));
% Two lines will be used for determining K2 in the carpet plot
Adata33{1} = F33A{idxA1};
Adata33{2} = F33A{idxA2};
% And for L-lines
% Temporary reduced vector
F33Ltmp        = F33Lvec;
F33Ltmp(idxL1) = Inf; % take out the previous match by setting to inf
[~, idxL2] = min(abs(F33Ltmp - in.Fig3.L));
% Two lines will be used for determining K2 in the carpet plot
Ldata33{1} = F33L{idxL1};
Ldata33{2} = F33L{idxL2};
%%
% Determine the four closest intersections for the interpolation later
% Pre-allocation
diff = zeros(samplesize);
refpointsF33 = zeros(4,2);
% Cycle both closest lines
for i = 1:length(Adata33)
for j = 1:length(Ldata33)  
    % Set an output integer
    if isequal(i,2)
        z =  i+j;
    else 
        z = ceil((i+j)/2);
    end
    A = Adata33{i};
    L = Ldata33{j};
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
    refpointsF33(z,:)   = A(Arow,:);
end
end


% Interpolate to determine the values 
Aref = [F33Avec(idxA1);F33Avec(idxA2)];
Lref = [F33Lvec(idxL1);F33Lvec(idxL2)];
dA   = abs(Aref - in.Fig3.A);
dL   = abs(Lref - in.Fig3.L);

% Intersect lines of constant A to interpolate L
AP33(1,1) = sum(refpointsF33(1:2,1).*flip(dL))/sum(dL);
AP33(1,2) = interp1(refpointsF33(1:2,1), refpointsF33(1:2,2), AP33(1,1));
AP33(2,1) = sum(refpointsF33(3:4,1).*flip(dL))/sum(dL);
AP33(2,2) = interp1(refpointsF33(3:4,1), refpointsF33(3:4,2), AP33(2,1));
% Same, now for constant L to define A
LP33(1,1) = sum(refpointsF33([1;3],1).*flip(dA))/sum(dA);
LP33(1,2) = interp1(refpointsF33([1;3],1), refpointsF33([1;3],2), LP33(1,1));
LP33(2,1) = sum(refpointsF33([2;4],1).*flip(dA))/sum(dA);
LP33(2,2) = interp1(refpointsF33([2;4],1), refpointsF33([2;4],2), LP33(2,1));

% Combine to find intersection = final value in carpet plot
% Differences in X (1) and Y (2) directions for both A and L
DA(1) = (AP33(2,1) - AP33(1,1));
DA(2) = (AP33(2,2) - AP33(1,2));
DL(1) = (LP33(2,1) - LP33(1,1));
DL(2) = (LP33(2,2) - LP33(1,2));
% Slopes for the lines
slope(1)  = DA(2)/DA(1);
slope(2)  = DL(2)/DL(1);

% Determine the equations and intersection point of linear line segments
eqdata(1) = AP33(1,2) - slope(1)*AP33(1,1);
eqdata(2) = LP33(1,2) - slope(2)*LP33(1,1);
F33point(1) = (eqdata(2)-eqdata(1))/(slope(1)-slope(2));
F33point(2) = slope(1)*F33point(1) + eqdata(1);
% Constant K1_1 is the output of Figure 3-1
K1C        = F33point(2);

% %% Plot
% % Creation of figure window with properties 
% Fig3 = figure();
% set(Fig3,'Name','ESDU 76015 FIG-3C','Color',[0.8510 0.9961 0.9961]);
% % Determines constant K1_1. Plot present to verify correctness of the interpolation
% % Preliminaries (bounds of the plot and names for the text labels)
% pbound = [0,1,0,0.18];
% f1A = @(x) sprintf('   %-.0f',x);
% f1L = @(x) sprintf('   %-.2f',x);
% Acell = cellfun(f1A, num2cell(F33Avec), 'UniformOutput', false);
% Lcell = cellfun(f1L, num2cell(F33Lvec), 'UniformOutput', false);
% hold on
% % Plot the lines of constant AR*tan(Lambda0.5)
% for i = 1:length(F33A)
%     pdata1 = F33A{i};
%     plot(pdata1(:,1),pdata1(:,2),'--r')
%     % Optional: show the original data points as imported
%      % pdata2 = F4Bin{i};
%      % plot(pdata2(:,1),pdata2(:,2),'.','Color',[0.6 0.6 0.6])
%     text(pdata1(1,1),pdata1(1,2)+5e-3,Acell{i},'HorizontalAlignment','right');
% end
% 
% % Plot the lines of constant lambda (taper)
% for i = 1:length(F33L)
%     % This plot is the polynomial created at the start
%     pdata1 = F33L{i};
%     plot(pdata1(:,1),pdata1(:,2),'-k')
%     % Optional: show the original data points as imported
%      % pdata2 = F4Ain{i};
%      % plot(pdata2(:,1),pdata2(:,2),'.','Color',[0.6 0.6 0.6])
%     text(pdata1(end,1),pdata1(end,2),Lcell{i},'HorizontalAlignment','left');
% end
% % % Reference points are used for the initial linear interpolation
% % for i = 1:length(refpointsF33)
% %     plot(refpointsF33(i,1),refpointsF33(i,2),'ob');
% % end
% % These lines show the active data to be used by the interpolation for F
% % for i = 1:length(Adata33)
% %     plot(Adata33{i}(:,1),Adata33{i}(:,2),'-b');
% %     plot(Ldata33{i}(:,1),Ldata33{i}(:,2),'-b');
% % end
% % Where AP33 and BP are the lines showing the final point of interest (intersection)
% plot(AP33(:,1),AP33(:,2),':k')
% plot(LP33(:,1),LP33(:,2),':k')
% % Finally, the point of interest
% plot(F33point(1),F33point(2),'*r','MarkerSize',8)
% % Finalization
% text(0.25,max(pbound(3:4))*0.6,'$A \tan{\Lambda_{0.5}}$','Interpreter','LaTex','Fontsize',12,'HorizontalAlignment','right');
% text(max(pbound(1:2))*0.9,0.13,'$\lambda$','Interpreter','LaTex','Fontsize',12,'HorizontalAlignment','left');
% labelF33 = text(0.16,0.01,'$c.  \frac{d}{b} = 0.16$','Interpreter','LaTex');
% set(labelF33,'Fontsize',10,'HorizontalAlignment','right','EdgeColor','k','BackgroundColor','w');
% % Set grid and scale, disable x-axis ticker and set the label for F
% grid minor, axis(pbound)
% set(gca,'XTick',[],'Color',[0.8510 0.9961 0.9961])
% ylabel('$K_1$','Interpreter','LaTex');
end