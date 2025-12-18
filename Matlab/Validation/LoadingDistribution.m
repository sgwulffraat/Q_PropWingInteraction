clear all
file = 'TP_tip_high_02_kink0_ATRairfoil__0.200_0.8735_0.25_0.030.mat';


data = load(sprintf('Data/%s',file));

stripdata = data.obj.Results.AVLVLM.DesignCruise.CLPullup.Surfaces.MainWing;

stripdata_ = readtable('Data/Strip_idx_16.dat');

%% CL
figure('Name', 'liftditribution')
hold on
plot([-flip(stripdata.Y), stripdata.Y], [flip(stripdata.Cl), stripdata.Cl] )
plot(stripdata_.y, stripdata_.cl)


%% save
% get list of all figures
% base = get(0,'Children');
% for i = 1:length(base)
%     handle = base(i);
% 
%     % Fig file
%     savefig(handle, strcat([folder,'/',handle.Name,'.fig'])); 
%     % PNG file
%     saveas(handle, strcat([folder,'/',handle.Name,'.png'])); 
%     % EPS file
%     saveas(handle,strcat([folder,'/',handle.Name,'.eps']), 'epsc');
% 
% end
% 

