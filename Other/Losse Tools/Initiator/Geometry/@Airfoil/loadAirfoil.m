function Data = loadAirfoil(obj,Name)
% Load airfoil data from the airfoil database

Directory = strcat('Data',filesep,'AirfoilDB');
file = strcat(Directory,filesep,Name,'.dat');
try
    import = importdata(file);
    if isstruct(import)
        Data = import.data;
    else
        Data = import;
    end

catch exception
    if strcmpi(exception.identifier,'MATLAB:importdata:FileNotFound')
        error(['Airfoil data file "', file '" is not in ' Directory]);
    else
        rethrow(exception)
    end
end

if size(Data,1)>2 && size(Data,2)<2
    error('Airfoil data file not read properly, check the data file!')
end

end