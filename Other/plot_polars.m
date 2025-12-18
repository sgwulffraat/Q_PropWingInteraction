
% files = ["vgk/NACA663-418_Re10000000_M0.60.txt",
%     "vgk/NACA663-418_Re20000000_M0.60.txt" ];
% 
% 
% files = ["vgk/NACA663-418_Re10000000_M0.50.txt",
%     "vgk/NACA663-418_Re20000000_M0.50.txt" ,
%    "xfoil/NACA663-418_Re10000000_M0.50.txt",
%     "xfoil/NACA663-418_Re20000000_M0.50.txt" ];
files = ["vgk/ATR72Smoothed/ATR72Smoothed_Re20000000_M0.62.txt",
    "xfoil/ATR72Smoothed/ATR72Smoothed_Re20000000_M0.62.txt"];
% 
%  files = ["vgk/NACA662-415_Re10000000_M0.60.txt",
%     "xfoil/RAE2822_Re10000000_M0.60.txt"];

%myDir = 'Polars';
%myFiles = dir(fullfile(myDir,'*.txt'));

%file = myFiles(k).name;
%filename = sprintf('%s/%s', myDir, file);
for file = 1:length(files)
    filename = files(file);
    string = split(filename,'_');
    A = readtable(filename);
    data = table2array(A);

%     B = importdata(filename);
%     Re = B.data(1);
%     M = B.data(2);
% 
%     disp(M)
%     disp(Re)
    plot(data(:,1),data(:,2))
    hold on
end

xlabel('Alpha')
ylabel('Cl')
files = erase(files, '_');
%files = erase(files, 'vgk/');
files = erase(files, '.txt');
legend(files)
