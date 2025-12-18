function generateDB(obj,dirDB,excelFile,ACsheets,Esheets)

%% Aircraft sheets

for i = 1:length(ACsheets)

    [~,~,raw] = xlsread([dirDB, excelFile],ACsheets{i},'','basic');

    % Split header and data
    head = raw(1,:);
    data = raw(2:end,:);
    
    % Store to struct
    dbData = cell2struct(data,head,2);
    
    % % Chauvenets criterion based on OEM/MTOM
    % MTOM = arrayfun(@(x) x.MTOM, dbData);
    % OEM = arrayfun(@(x) x.OEM, dbData);
    %
    % n = length(MTOM);
    % val = OEM./MTOM;
    % mu = mean(val);
    % sigma = std(val);
    % z = abs(val - mu)/sigma;
    %
    % chauvcrit = (n * erfc(z)) >= 0.5;
    %
    % % Write data to property
    % DB = dbData(chauvcrit);
    
    DB = dbData;
    
    save([dirDB ACsheets{i} '.mat'],'DB')
end



%% Engines sheets

for i = 1:length(Esheets)
    
    [~,~,raw] = xlsread(excelFile,Esheets{i},'','basic');

    % Split header and data
    head = raw(1,:);
    data = raw(2:end,:);

    % Store to struct
    dbData2 = cell2struct(data,head,2);
    
    % if isfield(dbData2,'StaticThrust') && isfield(dbData2,'Length')
    %     % Chauvenets criterion based on Length/Thrust
    %     EThrust = arrayfun(@(x) x.StaticThrust, dbData2);
    %     ELength = arrayfun(@(x) x.Length, dbData2);
    % 
    %     n = length(EThrust);
    %     val = ELength./EThrust;
    %     mu = mean(val);
    %     sigma = std(val);
    %     z = abs(val - mu)/sigma;
    % 
    %     chauvcrit = (n * erfc(z)) >= 0.5;
    % 
    %     DB = dbData2(chauvcrit);
    % else
        DB = dbData2;
    % end


    save([dirDB Esheets{i} '.mat'],'DB')

end

end
