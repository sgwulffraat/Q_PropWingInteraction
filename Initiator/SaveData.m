function SaveData(obj,path,Append)
%path = 'D:/mfmhoogreef/My Documents/TU Delft - surfdrive/Papers and Conferences/SCITECH2019/turboprop/'


if nargin == 2
    Append= [];
end
global Output


AClist = {obj.Aircraft.Name};
ACno = 1;
ACobj = obj;
Output = CollectData(obj,AClist{ACno});
mkdir([strcat(path,'Data/Figures/'),AClist{ACno},Append])
mkdir([strcat(path,'Data/Objects/'),Append])
mkdir([strcat(path,'Data/Input/'),Append])
mkdir([strcat(path,'Data/Output/'),Append])
save([strcat(path,'Data/Objects/'),AClist{ACno},Append,'Obj'],'ACobj');
copyfile([AClist{ACno},'.xml'],[strcat(path,'Data/Input/'),AClist{ACno},Append,'.xml'])
obj.Controller.showFigures
hFigs = get(0,'children');
for iPic=1:length(hFigs)
    try
        saveas(hFigs(iPic), [strcat(path,'Data/Figures/'),AClist{ACno},Append,'/',hFigs(iPic).Name], 'fig');
    catch
        saveas(hFigs(iPic), [strcat(path,'Data/Figures/'),AClist{ACno},Append,'/','figure' num2str(iPic)], 'fig');
    end
end
copyfile([AClist{ACno},'-converged.mat'],[strcat(path,'Data/Output/'),AClist{ACno},Append,'-converged.mat']);

% fid = fopen([strcat(path,'Data/Output/'),AClist{ACno},Append,'.dat'],'w');

% fld = fieldnames(Output);
% for i = 1:length(fld)
%     fprintf(fid,'%.4f\n',Output.(fld{i}));
% end
% fclose(fid)

end