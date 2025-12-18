% 

clear all
close all

data = readtable('Data/fig24_ex_data.txt');
data_val = readtable('Data/fig24_data.dat');

ps = {1, 3, 5};
Js = {'Prop-off', 'J=1.0', 'J=0.9', 'J=0.8', 'J=0.7', };
c =  gray(length(ps)+1);
c = c(1:end-1, :);
ls = {'-','-.', '--' };

%%%%% CL
figure('Name', 'CL_p')
hold on
for i = 1:length(ps)
    p = ps{i};
    data_ = data(data.polar == (p),:);
    data_val_ = data_val(data_val.Polar == p,:);
    
    pl(i) = plot(data_.AoA, data_.CL,ls{i}, 'Color', c(1,:), 'LineWidth' , 1.5);
    p2(i) = plot(data_val_.AoA, data_val_.CL, ls{i}, 'Color', c(3,:),  'LineWidth' , 1);
    leg{i} = Js{p};
    
end


xlim([-8, 16])
ylim([-0.5, 1.5])
%xticksl = [-8,-6,-4,-2,0,2,4,6,8,10,12,14,16];
%yticksl = [0, 0.5, 1];
xticks = [-8,-7,-6,-5,-4,-3,-2,-1,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16];
yticks = [-0.5,-0.25,0,0.25, 0.5, 0.75,1,1.25, 1.5];
%set(gca,'xticklabel',xticksl)
%set(gca,'yticklabel',yticksl)
set(gca,'xtick',xticks)
set(gca,'ytick',yticks)
xlabel('\alpha [deg]')
ylabel('C_L [-]')
lgd = legend([pl,p2], [leg,leg]);
lgd.NumColumns = 2;
grid
lgd.Title.String = {'Experiment     Numerical'};

%%% CD
figure('Name', 'CD_p')
hold on
for i = 1:length(ps)
    p = ps{i};
    data_ = data(data.polar == (p),:);
    data_val_ = data_val(data_val.Polar == p,:);
    
    pl(i) = plot(data_.CD, data_.CL,ls{i}, 'Color', c(1,:), 'LineWidth' , 1.5);
    p2(i) = plot(data_val_.CD, data_val_.CL, ls{i}, 'Color', c(3,:),  'LineWidth' , 1);
    leg{i} = Js{p};
    
end


xlim([-0.2, 0.2])
ylim([-0.5, 1.5])
xticks = [-0.15,-0.1, -0.05, 0, 0.05, 0.1,0.15];
yticks = [0, 0.5, 1];
%xticksl = [-0.15,-0.1, -0.05, 0, 0.05, 0.1];
%yticksl = [0, 0.5, 1];
set(gca,'xtick',xticks)
set(gca,'ytick',yticks)
xlabel('C_D [-]')
ylabel('C_L[-]')
%lgd = legend([pl,p2], [leg,leg]);
%lgd.NumColumns = 2;
grid
%lgd.Title.String = {'Experiment     Numerical'};



%lgd.Title.String = 'Beta [deg]';
%set(gcf, 'Position', [1070,354,560,239])