
myDir = 'Polars';
myFiles = dir(fullfile(myDir,'*.txt'));

for k = 1:length(myFiles)
    file = myFiles(k).name;
    filename = sprintf('Polars/%s', file);
    A = readtable(filename);
    data = table2array(A);

    B = importdata(filename);
    Re = B.data(1);
    M = B.data(2);



    airfoil = 'NACA663-418';
    file_name =  sprintf('Polars2/%s_Re%i_M%.2f.txt', airfoil, Re, M);

    fid = fopen(file_name,'w+');

            fprintf(fid, '%s\n', airfoil);
            fprintf(fid, '%i\n', Re);
            fprintf(fid,'%.2f\n', M);
            fprintf(fid,'.\n');             % 1 for viscous run
            fprintf(fid,'.\n'); 
            fprintf(fid,'.\n'); 
            fprintf(fid,'alpha,cl,cd,cdp,cm \n'); 
            for i = 1:size(data,1)
                res = data(i,:);
                alpha = res(1);
                cl = res(2);
                cd = res(3);
                cdp = res(4);
                cm = res(5);
                fprintf(fid, '%.1f, %f, %f, %f, %f\n', alpha,cl,cd,cdp,cm);
            end
      fclose(fid);
end