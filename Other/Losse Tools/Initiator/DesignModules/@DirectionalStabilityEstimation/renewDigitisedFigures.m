function renewDigitisedFigures(obj)
%READDATA Reads data from Excel file

directory = ['.' filesep 'Tools' filesep 'DigitisedFigures' filesep];
file = [directory 'DigitisedFigures.xlsx'];
fileDir = dir(file);
reference = 'DEDB_Nacelle_Fits.mat'; % Make this the last file to be read/saved!
renewData = false;
if exist([directory reference],'file')
    refFile = dir([directory reference]);
    dateMAT = datevec(refFile.date);
    dateXLS = datevec(fileDir.date);
    if etime(dateMAT,dateXLS) < 0 % compare times
        renewData = true;
    end
else
    renewData = true;
end

if renewData
    fprintf('Renewing digitised figures.\n')

    %% Raymer figure 4.21
    Raymer4_21 = xlsread(file,'Raymer4_21','','basic');
    
    SweepQC = Raymer4_21(:,1);
    AR.transonic = Raymer4_21(:,2);
    AR.subsonic = Raymer4_21(:,3);
    AR.subsonicDelta = Raymer4_21(:,4);

    save([directory 'Raymer4_21'],'SweepQC','AR')
    
    %% Datcom figure 4.1.3.4-24b
    Datcom413424b = xlsread(file,'Datcom413424b','','basic');
    
    TaperC1 = Datcom413424b(:,1);
    C1 = Datcom413424b(:,2);
    TaperC2 = Datcom413424b(:,3);
    C2 = Datcom413424b(:,4);
    
    save([directory 'Datcom413424b'],'TaperC1','C1','TaperC2','C2')
    
    %% Lift curve slope
    CLalpha = xlsread(file,'CLalpha','','basic');
    
    Sweeps = [0 30 40 50 60];
    for i = [0 1 2 3]
        AspectRatios = CLalpha(3:end,1+i*6);
        CLalphas = CLalpha(3:end,2+i*6:6+i*6);
        
        name = sprintf('Taper_%.0f',100*CLalpha(1,1+i*6));
        [X,Y,Z] = prepareSurfaceData(AspectRatios,Sweeps,CLalphas.');
        CLalphaFit.(name) = fit([X,Y],Z,'cubicinterp');
    end
    CLalphaFit.Help = 'Evaluate a fit using "Taper_xxx(AR,Sweep in degrees)"';
    
    save([directory 'CLalphaFigure'],'CLalphaFit')
    
    %% Effects of flap deflection on side force and yawing moment coefficients
    deltaC = xlsread(file,'ObertI14right','','basic');
    
    DeltaCyb.flapAngle = deltaC(1,2:5);
    DeltaCnb.flapAngle = deltaC(1,6:9);
    deltaC = deltaC(2:end,:); % clear row from data
    DeltaCyb.rudderAngle = deltaC(:,1);
    DeltaCnb.rudderAngle = deltaC(:,1);
    DeltaCyb.value = deltaC(:,2:5);
    DeltaCnb.value = deltaC(:,6:9);
    
    save([directory 'DeltaCyb_Flaps'],'DeltaCyb')
    save([directory 'DeltaCnb_Flaps'],'DeltaCnb')
    
    %% Endplate effect of fuselage on vertical tail
    A_Aref = xlsread(file,'ObertI39top','','basic');
    
    span_height06 = A_Aref(:,1);
    a_aref06 = A_Aref(:,2);
    span_height1 = A_Aref(:,3);
    span_height1 = span_height1(~isnan(span_height1));
    a_aref1 = A_Aref(:,4);
    a_aref1 = a_aref1(~isnan(a_aref1));
    
    % Force equal abscissa
    Span_Height_Ratio = unique(sort([span_height06; span_height1]));
    A_Aref06 = interp1(span_height06,a_aref06,Span_Height_Ratio);
    A_Aref1 = interp1(span_height1,a_aref1,Span_Height_Ratio);
    
    save([directory 'A_Aref_Endplate'],'Span_Height_Ratio','A_Aref06','A_Aref1');
    
    %% Endplate effect of horizontal tail on vertical tail, Factor Kvh
    K = xlsread(file,'ObertI43top','','basic');
    
    zhbv = [0 0.85 0.95];
    ShSv = K(:,1);
    Kvhdata = K(:,2:4);
    
    [X,Y,Z] = prepareSurfaceData(ShSv,zhbv,Kvhdata.');
    Kvh.Fit = fit([X,Y],Z,'cubicinterp');
    Kvh.Help = 'Evaluate fit using Kvh.Fit(ShSv,zhbv)';
    
    save([directory 'Kvh_HT_Fit'],'Kvh');
    
    %% Endplate effect of horizontal tail on vertical tail, Correction on Kvh
    Kratio = xlsread(file,'ObertI43bottom','','basic');
    
    ShSv_figure = Kratio(:,1);
    Kvh_ratio = Kratio(:,2);
    
    save([directory 'Kvh_ratio'],'ShSv_figure','Kvh_ratio');
    
    %% Fuselage-fin interference factor, sideslip
    Eratio = xlsread(file,'ObertI46top','','basic');
    
    bvdv_figure = Eratio(:,1);
    FuseFinSideslip = Eratio(:,2);
    
    save([directory 'FuseFinIntSideslip'],'bvdv_figure','FuseFinSideslip');
    
    %% Engine nacelle sidewash effect on vertical tail
    DEDB = xlsread(file,'ObertI56top','','basic');
    
    xcrv_figure = DEDB(:,1);
    range = find(~isnan(DEDB(:,6)));
    DEDB(:,6) = interp1(xcrv_figure(range),DEDB(range,6),xcrv_figure,'linear','extrap');
    DEDB(:,7) = interp1(xcrv_figure(range),DEDB(range,7),xcrv_figure,'linear','extrap');
    DEDB = DEDB(:,2:end);
        
    save([directory 'DEDB_Nacelle_Fits'],'xcrv_figure','DEDB');
    
end

end

