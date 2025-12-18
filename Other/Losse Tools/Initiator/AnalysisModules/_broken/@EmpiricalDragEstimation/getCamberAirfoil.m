function camber_angle = getCamberAirfoil(obj, aftsection, airfoil)

%% Replaced code
[afShared] = airfoil.formatAirfoil;
camber_at_aftsection = interp1(afShared(:,1),afShared(:,5),aftsection);
camber_angle = atand(camber_at_aftsection/(1-aftsection));

% J.Y. Boersma 2016

%% Original code

% afDir = strcat('AnalysisModules',filesep,'@EmpiricalDragEstimation',filesep);
% id = randstr(10);
%
% filePath = strcat(afDir,id,'_',file,'.dat');
% fid = fopen(filePath,'w');
% for j = 1:size(afData,1)
%     fprintf(fid,'%g %g\n',afData(j,:));
% end
% fclose(fid);
% 
% airfoil = importdata((strcat(id,'_',file,'.dat')));
% 
% if isstruct(airfoil)
%     airfoil = airfoil.data;
%     indices = find(airfoil(:,1)==0);
%     up_i = indices(1,1);
%     low_i = indices(2,1);
%    if low_i ~= length(airfoil(:,1)) && up_i <= 4 %check if the coordinates 
% %        are set up as continuous airfoil-line (front-rear-front/ rear-front-rear),
% %        or if not i.e. upper and lower separately (both starting from front or rear)
%        airfoil = [airfoil(up_i:low_i-1,:);
%                flipud(airfoil(low_i:end,:))];
%    end
% end
% 
% xaft_sec_i = find(airfoil(:,1) >= aftsection  );
% xaft_sec = airfoil(xaft_sec_i,1);
% yaft_sec = airfoil(xaft_sec_i,2);
% split_uplow = length(yaft_sec)/2;
% upp = [xaft_sec(1:split_uplow) yaft_sec(1:split_uplow)];
% low = flipud([xaft_sec(split_uplow+1:end) yaft_sec(split_uplow+1:end)]);
% 
% cambline = flipud((upp+low)/2);
% cambline_p = polyfit(cambline(:,1),cambline(:,2),1);
% height = aftsection*cambline_p(1,1)+cambline_p(1,2);
% camber = rad2deg(tan(height/(1-aftsection)));
% 
% delete([afDir id '*.dat']);

end