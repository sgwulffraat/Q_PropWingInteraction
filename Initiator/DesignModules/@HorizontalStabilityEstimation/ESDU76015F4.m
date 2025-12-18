function [K2] = ESDU76015F4(obj,AR,Beta,Lambda05)
%% Input processing
samplesize = 100;
path = cd;
csvdata = fullfile('External','ESDU76015','Data');
csvpath = fullfile(path,csvdata);

in.Fig4.A = AR*tand(Lambda05);
in.Fig4.B = Beta*AR;
% Check values
if in.Fig4.A > 7
    warning('Value of AR*tan(Lambda 0.5c) exceeds carpet plot')
end
if in.Fig4.B > 10 || in.Fig4.B < 4
    warning('Value of Beta*AR exceeds carpet plot')
    % Specific case when in.Fig4.B exceeds 10, as all values of K2 will be 0
    if in.Fig4.B > 10
        K2 = 0;
        return
    end
end

%% Figure 4
% Initialize variables.
% Lines of constant Beta*AR (varying from 4 to 10)
F4Bvec = 4:10;
filenames = {'Fig4B4','Fig4B5','Fig4B6','Fig4B7','Fig4B8','Fig4B9','Fig4B10'};
% Format for each line of text:
formatSpec = '%f%f%[^\n\r]';
delimiter = '\t';
% Cycle through csv data
for i = 1:length(filenames)
    filename = fullfile(csvpath,horzcat(filenames{i},'.csv'));
    % Open the text file.
    fileID = fopen(filename,'r');
    % Read columns of data according to the format.
    dataArray = textscan(fileID, formatSpec, 'Delimiter', delimiter, 'TextType', 'string',  'ReturnOnError', false);
    fclose(fileID);
    % Allocate imported array to column variable names
    F4Bin{i} = [dataArray{:, 1},dataArray{:, 2}];
    
    % Extend sample points for smooth splines and root-finding later
    x = linspace(min(dataArray{:,1}),max(dataArray{:,1}),samplesize);
    y = spline(dataArray{:,1},dataArray{:,2},x);
    F4B{i} = [x', y'];
end
clear filenames  fileID filename  dataArray

% Lines of constant AR tan(Lambda0.5) (varying from 1 to 7)
F4Avec = 1:7;
filenames = {'Fig4A1','Fig4A2','Fig4A3','Fig4A4','Fig4A5','Fig4A6','Fig4A7'};
% Format for each line of text:
formatSpec = '%f%f%[^\n\r]';
delimiter = '\t';
% Cycle through csv data
for i = 1:length(filenames)
    filename = fullfile(csvpath,horzcat(filenames{i},'.csv'));
    % Open the text file.
    fileID = fopen(filename,'r');
    % Read columns of data according to the format.
    dataArray = textscan(fileID, formatSpec, 'Delimiter', delimiter, 'TextType', 'string',  'ReturnOnError', false);
    fclose(fileID);
    % Allocate imported array to column variable names
    F4Ain{i} = [dataArray{:, 1},dataArray{:, 2}];
    % Create polynomial fit in the (scattered) data using LS
    p = polyfit(dataArray{:,1},dataArray{:,2},3);
    x = linspace(min(dataArray{:,1}),max(dataArray{:,1}),samplesize);
    y = polyval(p,x);
    F4A{i} = [x', y'];
end
clear filenames dataArray fileID filename 

% Find closest match in A-vector and B-vector
[~, idxA1] = min(abs(F4Avec - in.Fig4.A));
[~, idxB1] = min(abs(F4Bvec - in.Fig4.B));

% Data-set collection for A-lines
% Temporary reduced vector
F4Atmp        = F4Avec;
F4Atmp(idxA1) = Inf; % take out the previous match by setting to inf
[~, idxA2] = min(abs(F4Atmp - in.Fig4.A));
% Two lines will be used for determining K2 in the carpet plot
Adata{1} = F4A{idxA1};
Adata{2} = F4A{idxA2};
% And for B-lines
% Temporary reduced vector
F4Btmp        = F4Bvec;
F4Btmp(idxB1) = Inf; % take out the previous match by setting to inf
[~, idxB2] = min(abs(F4Btmp - in.Fig4.B));
% Two lines will be used for determining K2 in the carpet plot
Bdata{1} = F4B{idxB1};
Bdata{2} = F4B{idxB2};

% Determine the four closest intersections for the interpolation later
% Pre-allocation
diff = zeros(samplesize);
refpointsF4 = zeros(4,2);
% Cycle both closest lines
for i = 1:length(Adata)
for j = 1:length(Bdata)  
    % Set an output integer
    if isequal(i,2)
        z =  i+j;
    else 
        z = ceil((i+j)/2);
    end
    A = Adata{i};
    B = Bdata{j};
    % Iterate all points to determine the closest match using least-squares
    for p = 1:length(A)
        for q = 1:length(B) 
            diff(p,q) = sqrt((A(p,1)-B(q,1))^2 + (A(p,2)-B(q,2))^2);
        end
    end
    % Index of minimum value
    [~,ind] = min(diff(:));
    % Convert back to a row number to be used in the N-vector
    [Arow, ~] = ind2sub(size(diff),ind);
    refpointsF4(z,:)   = A(Arow,:);
end
end


% Interpolate to determine the values 
Aref = [F4Avec(idxA1);F4Avec(idxA2)];
Bref = [F4Bvec(idxB1);F4Bvec(idxB2)];
dA   = abs(Aref - in.Fig4.A);
dB   = abs(Bref - in.Fig4.B);

% Intersect lines of constant A to interpolate B
AP(1,1) = sum(refpointsF4(1:2,1).*flip(dB))/sum(dB);
AP(1,2) = interp1(refpointsF4(1:2,1), refpointsF4(1:2,2), AP(1,1));
AP(2,1) = sum(refpointsF4(3:4,1).*flip(dB))/sum(dB);
AP(2,2) = interp1(refpointsF4(3:4,1), refpointsF4(3:4,2), AP(2,1));
% Same, now for constant B to define A
BP(1,1) = sum(refpointsF4([1;3],1).*flip(dA))/sum(dA);
BP(1,2) = interp1(refpointsF4([1;3],1), refpointsF4([1;3],2), BP(1,1));
BP(2,1) = sum(refpointsF4([2;4],1).*flip(dA))/sum(dA);
BP(2,2) = interp1(refpointsF4([2;4],1), refpointsF4([2;4],2), BP(2,1));

% Combine to find intersection = final value in carpet plot
% Differences in X (1) and Y (2) directions for both A and B
DA(1) = (AP(2,1) - AP(1,1));
DA(2) = (AP(2,2) - AP(1,2));
DB(1) = (BP(2,1) - BP(1,1));
DB(2) = (BP(2,2) - BP(1,2));
% Slopes for the lines
slope(1)  = DA(2)/DA(1);
slope(2)  = DB(2)/DB(1);

% Determine the equations and intersection point of linear line segments
eqdata(1) = AP(1,2) - slope(1)*AP(1,1);
eqdata(2) = BP(1,2) - slope(2)*BP(1,1);
F4point(1) = (eqdata(2)-eqdata(1))/(slope(1)-slope(2));
F4point(2) = slope(1)*F4point(1) + eqdata(1);
% Constant K2 is the output of Figure 4
K2        = F4point(2);


% %% Plot
% % Determines constant K2. Plot present to verify correctness of the interpolation
% % Preliminaries (bounds of the plot and names for the text labels)
% pbound = [0,1,0,0.025];
% f1 = @(x) sprintf('   %-.0f',x);
% Bcell = cellfun(f1, num2cell(F4Bvec), 'UniformOutput', false);
% Acell = cellfun(f1, num2cell(F4Avec), 'UniformOutput', false);
% % Creation of figure window with properties 
% Fig4 = figure();
% set(Fig4,'Name','ESDU 76015 FIG-4','Color',[0.8510 0.9961 0.9961]);
% hold on
% % Plot the lines of constant Beta*AR
% for i = 1:length(F4B)
%     plotdata = F4B{i};
%     plot(plotdata(:,1),plotdata(:,2),'--r')
%     % Optional: show the original data points as imported
%      % pdata2 = F4Bin{i};
%      % plot(pdata2(:,1),pdata2(:,2),'.','Color',[0.6 0.6 0.6])
%     text(plotdata(end,1)+1e-3,plotdata(end,2),Bcell{i},'HorizontalAlignment','left');
% end
% % Plot the lines of constant AR*tan(Lambda0.5)
% for i = 1:length(F4A)
%     % This plot is the polynomial created at the start
%     pdata1 = F4A{i};
%     plot(pdata1(:,1),pdata1(:,2),'-k')
%     % Optional: show the original data points as imported
%      % pdata2 = F4Ain{i};
%      % plot(pdata2(:,1),pdata2(:,2),'.','Color',[0.6 0.6 0.6])
%     text(min(pdata1(:,1))+1e-3,max(pdata1(:,2))+1e-3,Acell{i},'HorizontalAlignment','right');
% end
% % Reference points are used for the initial linear interpolation
% % for i = 1:length(refpoints)
% %     plot(refpointsF4(i,1),refpointsF4(i,2),'ob');
% % end
% % These lines show the active data to be used by the interpolation for F
% % for i = 1:length(Adata)
% %     plot(Adata{i}(:,1),Adata{i}(:,2),'-b');
% %     plot(Bdata{i}(:,1),Bdata{i}(:,2),'-b');
% % end
% 
% % Where AP and BP are the lines showing the final point of interest (intersection)
% plot(AP(:,1),AP(:,2),':k')
% plot(BP(:,1),BP(:,2),':k')
% % Finally, the point of interest
% plot(F4point(1),F4point(2),'*r','MarkerSize',8)
% % Finalization
% text(0.3,max(pbound(3:4))*0.8,'$A \tan{\Lambda_{0.5}}$','Interpreter','LaTex','Fontsize',12,'HorizontalAlignment','right');
% text(max(pbound(1:2))*0.95,0.012,'$\beta A$','Interpreter','LaTex','Fontsize',12,'HorizontalAlignment','right');
% % Set grid and scale, disable x-axis ticker and set the label for F
% grid minor, axis(pbound)
% set(gca,'XTick',[],'Color',[0.8510 0.9961 0.9961])
% ylabel('$K_2$','Interpreter','LaTex');
end