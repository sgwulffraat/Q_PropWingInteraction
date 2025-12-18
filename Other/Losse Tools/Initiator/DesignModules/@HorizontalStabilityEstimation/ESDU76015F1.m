function [F] = ESDU76015F1(obj,n,m,cr)
%% Input processing
samplesize = 80;
path = cd;
csvdata = fullfile('External','ESDU76015','Data');
csvpath = fullfile(path,csvdata);

in.Fig1.n = n/cr;
in.Fig1.m = m/cr;
% if in.Fig1.n > 5 || in.Fig1.n < 1
%     warning('Value of n/cr exceeds carpet plot')
% end
% if in.Fig1.m > 4 || in.Fig1.m < 0.5
%     warning('Value of m/cr exceeds carpet plot')
% end

%% Data
% X-axis: n/a
% Y-axis: F
% -----------------------------------------------
% Lines of constant n/c_r (varying from 1 to 5)
F1N      = 1:5;
% F1NdataX(1,:) = [0.4997,0.5113,0.5288,0.5430,0.5546,0.5798,0.6018,0.6102,0.6328,0.6529,0.6658,0.6813,0.7098,0.7214,0.7382,0.7770,0.8041,0.8326,0.8597,0.8882];
% F1NdataY(1,:) = [1.1024,1.2955,1.5997,1.8337,2.0326,2.4538,2.8165,2.9511,3.3079,3.6355,3.8461,4.1152,4.5950,4.7880,5.0630,5.7241,6.1804,6.6601,7.1398,7.5961];
% F1NdataX(2,:) = [0.3885,0.4047,0.4240,0.4441,0.4784,0.4997,0.5210,0.5365,0.5546,0.5779,0.5986,0.6109,0.6302,0.6503,0.6658,0.6858,0.7091,0.7214,0.7408,0.7770];
% F1NdataY(2,:) = [1.5186,1.7409,2.0158,2.3083,2.8289,3.1858,3.5661,3.8469,4.1745,4.5489,4.8882,5.0754, 5.3913,5.7189,5.9705,6.2923,6.6667,6.8773,7.1815,7.7665];
% F1NdataX(3,:) = [0.2780,0.3025,0.3258,0.3336,0.3439,0.3685,0.3885,0.4040,0.4215,0.4441,0.4654,0.4900, 0.4990,0.5313,0.5553,0.5785,0.5973,0.6109,0.6374,0.6658];
% F1NdataY(3,:) = [2.0108,2.3150,2.6075,2.7069,2.8531,3.2275,3.5669,3.8243,4.1285,4.5029,4.8422,5.2166,5.3628,5.8484,6.2169,6.5855,6.8780,7.0769,7.4981,7.9368];
% F1NdataX(4,:) = [0.1668,0.1823,0.2075,0.2217,0.2469,0.2650,0.2773,0.3019,0.3329,0.3536,0.3775,0.3885,0.4221,0.4441,0.4590,0.4829,0.4997,0.5171,0.5378,0.5546];
% F1NdataY(4,:) = [2.5089,2.7019,3.0061,3.1874,3.5326,3.8017,3.9830,4.3574,4.8254,5.1355,5.4864,5.6502,6.1416,6.4634,6.6915,7.0425,7.2882,7.5573,7.8381,8.1072];
% F1NdataX(5,:) = [0.0549,0.0730,0.0950,0.1105,0.1344,0.1545,0.1668,0.1875,0.2017,0.2224,0.2385,0.2631,0.2780,0.2980,0.3258,0.3336,0.3633,0.3885,0.4228,0.4441];
% F1NdataY(5,:) = [3.1065,3.2995,3.5335,3.7031,3.9838,4.2354,4.3933,4.6682,4.8671,5.1596,5.3936,5.7329,5.9377,6.2360,6.5987,6.7098,7.1369,7.4996,7.9734,8.2717];

% Read from CSV file for now 
% Initialize variables.
filenames = {'Fig1N1','Fig1N2','Fig1N3','Fig1N4','Fig1N5'};
% Format for each line of text:
formatSpec = '%f%f%[^\n\r]';
delimiter = ',';
% Cycle through csv data
for i = 1:length(filenames)
    filename = fullfile(csvpath,horzcat(filenames{i},'.csv'));
    % Open the text file.
    fileID = fopen(filename,'r');
    % Read columns of data according to the format.
    dataArray = textscan(fileID, formatSpec, 'Delimiter', delimiter, 'TextType', 'string',  'ReturnOnError', false);
    fclose(fileID);
    % Allocate imported array to column variable names
    F1NdataX(i,:) = dataArray{:, 1};
    F1NdataY(i,:) = dataArray{:, 2};
    % Extend sample points for smooth splines and root-finding later
    F1NnewX(i,:) = linspace(min(F1NdataX(i,:)),max(F1NdataX(i,:)),samplesize);
    F1NnewY(i,:) = spline(F1NdataX(i,:),F1NdataY(i,:),F1NnewX(i,:));
end
clear filenames dataArray fileID filename 
% -----------------------------------------------
% Lines of constant m/c_r (varying from 0.5 to 4)
F1M       = 0.5:0.5:4;
% Now, read from file
% Initialize variables.
filenames = {'Fig1M05','Fig1M10','Fig1M15','Fig1M20','Fig1M25','Fig1M30','Fig1M35','Fig1M40'};
% Format for each line of text:
formatSpec = '%f%f%[^\n\r]';
delimiter = ',';
% Cycle through csv data
for i = 1:length(filenames)
    filename = fullfile(csvpath,horzcat(filenames{i},'.csv'));
    % Open the text file.
    fileID = fopen(filename,'r');
    % Read columns of data according to the format.
    dataArray = textscan(fileID, formatSpec, 'Delimiter', delimiter, 'TextType', 'string',  'ReturnOnError', false);
    fclose(fileID);
    % Allocate imported array to column variable names
    F1MdataX(i,:) = dataArray{:, 1};
    F1MdataY(i,:) = dataArray{:, 2};
    % Extend sample points for smooth splines and root-finding later
    F1MnewX(i,:) = linspace(min(F1MdataX(i,:)),max(F1MdataX(i,:)),samplesize);
    F1MnewY(i,:) = spline(F1MdataX(i,:),F1MdataY(i,:),F1MnewX(i,:));
end
% -----------------------------------------------
% Find closest match in N-vector and M-vector
[~, idxN1] = min(abs(F1N - in.Fig1.n));
[~, idxM1] = min(abs(F1M - in.Fig1.m));

% Data-set collection for N-lines
% Temporary reduced vector
F1Ntmp        = F1N;
F1Ntmp(idxN1) = Inf; % take out the previous match by setting to inf
[~, idxN2] = min(abs(F1Ntmp - in.Fig1.n));
% Two lines will be used for determining F in the carpet plot
NdataX(1,:) = F1NnewX(idxN1,:);
NdataY(1,:) = F1NnewY(idxN1,:);
NdataX(2,:) = F1NnewX(idxN2,:);
NdataY(2,:) = F1NnewY(idxN2,:);

% And for M-lines
% Temporary reduced vector
F1Mtmp        = F1M;
F1Mtmp(idxM1) = Inf; % take out the previous match by setting to inf
[~, idxM2] = min(abs(F1Mtmp - in.Fig1.m));
% Again, two lines will be used for determining F in the carpet plot
MdataX(1,:) = F1MnewX(idxM1,:);
MdataY(1,:) = F1MnewY(idxM1,:);
MdataX(2,:) = F1MnewX(idxM2,:);
MdataY(2,:) = F1MnewY(idxM2,:);

% Determine the four closest intersections for the interpolation later
% Pre-allocation
diff = zeros(samplesize);
refpointsF1 = zeros(4,2);
% Cycle both closest lines
for i = 1:size(NdataX,1)
for j = 1:size(MdataX,1)  
    % Set an output integer
    if isequal(i,2)
        z =  i+j;
    else 
        z = ceil((i+j)/2);
    end
    % Create X - Y coordinate vector for minimum
    N = [NdataX(i,:)' NdataY(i,:)'];
    M = [MdataX(j,:)' MdataY(j,:)'];
    % Iterate all points to determine the closest match using least-squares
    for p = 1:length(N)
        for q = 1:length(M) 
            diff(p,q) = sqrt((N(p,1)-M(q,1))^2 + (N(p,2)-M(q,2))^2);
        end
    end
    % Index of minimum value
    [~,ind] = min(diff(:));
    % Convert back to a row number to be used in the N-vector
    [Nrow, ~] = ind2sub(size(diff),ind);
    refpointsF1(z,:)   = N(Nrow,:);
end
end

% Interpolate to determine the values 
Nref = [F1N(idxN1);F1N(idxN2)];
Mref = [F1M(idxM1);F1M(idxM2)];
dN   = abs(Nref - in.Fig1.n);
dM   = abs(Mref - in.Fig1.m);

% Intersect lines of constant N to interpolate M
NP(1,1) = sum(refpointsF1(1:2,1).*flip(dM))/sum(dM);
NP(1,2) = interp1(refpointsF1(1:2,1), refpointsF1(1:2,2), NP(1,1));
NP(2,1) = sum(refpointsF1(3:4,1).*flip(dM))/sum(dM);
NP(2,2) = interp1(refpointsF1(3:4,1), refpointsF1(3:4,2), NP(2,1));
% Same, now for constant M to define N
MP(1,1) = sum(refpointsF1([1;3],1).*flip(dN))/sum(dN);
MP(1,2) = interp1(refpointsF1([1;3],1), refpointsF1([1;3],2), MP(1,1));
MP(2,1) = sum(refpointsF1([2;4],1).*flip(dN))/sum(dN);
MP(2,2) = interp1(refpointsF1([2;4],1), refpointsF1([2;4],2), MP(2,1));

% Combine to find intersection = final value in carpet plot
% Differences in X (1) and Y (2) directions for both N and M
DN(1) = (NP(2,1) - NP(1,1));
DN(2) = (NP(2,2) - NP(1,2));
DM(1) = (MP(2,1) - MP(1,1));
DM(2) = (MP(2,2) - MP(1,2));
% Slopes for the lines
slope(1)  = DN(2)/DN(1);
slope(2)  = DM(2)/DM(1);

% Determine the equations and intersection point of linear line segments
eqdata(1) = NP(1,2) - slope(1)*NP(1,1);
eqdata(2) = MP(1,2) - slope(2)*MP(1,1);
F1point(1) = (eqdata(2)-eqdata(1))/(slope(1)-slope(2));
F1point(2) = slope(1)*F1point(1) + eqdata(1);
% Constant F is the output of Figure 1
F        = F1point(2);

% %% Plot
% % Determination of factor F based on the ratios indicated as N and M
% % Preliminaries
% pbound = [0,1,1,9];
% f1N = @(x) sprintf('   %-.0f',x);
% f1M = @(x) sprintf('   %-.1f',x);
% Ncell = cellfun(f1N, num2cell(F1N), 'UniformOutput', false);
% Mcell = cellfun(f1M, num2cell(F1M), 'UniformOutput', false);
% % Creation of figure window with properties 
% Fig1 = figure();
% set(Fig1,'Name','ESDU 76015 FIG-1','Color',[0.8510 0.9961 0.9961]);
% hold on
% % Plot the N data lines and add labels to each line indiciting lines of constant N
% for i = 1:size(F1NdataX,1)
%     plot(F1NnewX(i,:),F1NnewY(i,:),'-k')
%     text(F1NnewX(i,end),F1NnewY(i,end)*1.03,Ncell{i},'HorizontalAlignment','right');
% end
% % Do the same for all M data lines
% for i = 1:size(F1MdataX,1)
%     plot(F1MnewX(i,:),F1MnewY(i,:),'-k')
%     text(F1MnewX(i,end),F1MnewY(i,end),Mcell{i},'HorizontalAlignment','left');
% end
% % These lines show the active data to be used by the interpolation for F
% % plot(NdataX(1,:),NdataY(1,:),'-b');
% % plot(MdataX(1,:),MdataY(1,:),'-b');
% % plot(NdataX(2,:),NdataY(2,:),'-b');
% % plot(MdataX(2,:),MdataY(2,:),'-b');
% % Plot the four closest intersections of N & M
% %     for i = 1:length(refpointsF1)
% %         plot(refpointsF1(i,1),refpointsF1(i,2),'ob')
% %     end
% % Plot the reference point used to determine the constant for visual check
% plot(NP(:,1),NP(:,2),':k')
% plot(MP(:,1),MP(:,2),':k')
% plot(F1point(1),F1point(2),'*r','MarkerSize',8)
% % Label the sides with 'axis labels' 
% text(0.75,max(pbound(3:4))*0.95,'$\frac{n}{c_r}$','Interpreter','LaTex','Fontsize',16,'HorizontalAlignment','right');
% text(max(pbound(1:2))*0.9,4,'$\frac{m}{c_r}$','Interpreter','LaTex','Fontsize',16,'HorizontalAlignment','right');
% % Set grid and scale, disable x-axis ticker and set the label for F
% grid minor, axis(pbound)
% set(gca,'XTick',[],'Color',[0.8510 0.9961 0.9961])
% ylabel('$F$','Interpreter','LaTex');
end