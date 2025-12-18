clear all
close all

data = readtable('N250.xlsx');
data_val = readtable('N250_val.xlsx');

betas = {25, 27.5, 30, 32.5, 35};
c =  gray(length(betas)+1);
c = c(1:end-1, :);

figure('Name', 'N250_Ct')
hold on
for i = 1:length(betas)
    beta = betas{i};
    data_ = data(data.beta == (beta),:);
    data_val_ = data_val(data_val.Beta0_7R == beta,:);
    
    plot(data_.J, data_.Ct, 'Color', c(i,:))
    pl(i) = scatter(data_val_.J, data_val_.CT, 10, c(i,:), 'o');
    
end


xlim([0.4, 1.8])
ylim([0, 0.4])
xlabel('J [-]')
ylabel('C_T [-]')
lgd = legend(pl, {'25', '27.5', '30', '32.5', '35'});
lgd.Title.String = 'Beta [deg]';
set(gcf, 'Position', [1070,354,560,239])

figure('Name', 'N250_Cp')
hold on
for i = 1:length(betas)
    beta = betas{i};
    data_ = data(data.beta == beta,:);
    data_val_ = data_val(data_val.Beta0_7R == beta,:);
    
    plot(data_.J, data_.Cp, 'Color', c(i,:))
    pl(i) = scatter(data_val_.J, data_val_.CP, 10,c(i,:), 'o');
    
end

xlim([0.4, 1.8])
ylim([0, 0.5])
xlabel('J [-]')
ylabel('C_P [-]')
lgd = legend(pl, {'25', '27.5', '30', '32.5', '35'});
lgd.Title.String = 'Beta [deg]';
set(gcf, 'Position', [1070,354,560,239])

%% save figures
folder = 'figures/';

if ~exist(folder)
    mkdir(folder);
end

% get list of all figures
base = get(0,'Children');
for i = 1:length(base)
    handle = base(i);

    % Fig file
    savefig(handle, strcat([folder,'/',handle.Name,'.fig'])); 
    % PNG file
    saveas(handle, strcat([folder,'/',handle.Name,'.png'])); 
    % EPS file
    saveas(handle,strcat([folder,'/',handle.Name,'.eps']), 'epsc');

end

