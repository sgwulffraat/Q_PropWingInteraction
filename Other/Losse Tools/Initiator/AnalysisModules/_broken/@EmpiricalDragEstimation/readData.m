function readData(obj)
%READDATA Reads empirical data from Excel files

slash = filesep;
obj.DataDir = ['External' slash 'TorenbeekDrag' slash 'Data' slash];
file = strcat(obj.DataDir,'TorenbeekImages.xls');
fileDir = dir(file);
reference = 'CD_beta_p_data.mat'; % Make this the last file to be read/saved
renewData = false;
if exist([obj.DataDir reference],'file')
    refFile = dir([obj.DataDir reference]);
    dateMAT = datevec(refFile.date);
    dateXLS = datevec(fileDir.date);
    if etime(dateMAT,dateXLS) < 0 % compare times
        renewData = true;
    end
else
    renewData = true;
end

if renewData
    obj.showMessage('Reading data from Excel for empirical drag estimation')

    
    %read the data from image G3
    G3_data = xlsread(file,'G3','','basic');
    
    %split data in delta_f, thickness-to-chord and eta_delta
    G3_delta_f = G3_data(1,2:17);
    G3_toc = G3_data(2:6,1);
    G3_eta_delta = G3_data(2:6,2:17);
    
    %construct a meshgrid with delta_f and thickness-to-chord
    [X,Y] = meshgrid(G3_delta_f,G3_toc);
    
    eta_delta_split_data(:,:,1) = X;
    eta_delta_split_data(:,:,2) = Y;
    eta_delta_split_data(:,:,3) = G3_eta_delta;
    
    save([obj.DataDir 'eta_delta_split_data'],'eta_delta_split_data')
    
    %read the data from image G4
    G4_data = xlsread(file,'G4','','basic');
    
    G4_delta_f = G4_data(2,2:18);
    G4_cfc = G4_data(3:6,1);
    G4_eta_delta = G4_data(3:6,2:18);
    
    [G4_closed_X,G4_closed_Y] = meshgrid(G4_delta_f,G4_cfc);
    
    %G4_closed = interp2(G4_X,G4_Y,G4_eta_delta,30,0.25,'bicubic'); %deze moet gebruikt worden
    eta_delta_plain_closed_data(:,:,1) = G4_closed_X;
    eta_delta_plain_closed_data(:,:,2) = G4_closed_Y;
    eta_delta_plain_closed_data(:,:,3) = G4_eta_delta;
    
    
    G4_delta_f_open = G4_delta_f(3:7);
    G4_cfc_open = G4_cfc;
    G4_eta_delta_open = G4_data(13:16,4:8);
    
    [G4_open_X,G4_open_Y] = meshgrid(G4_delta_f_open,G4_cfc_open);
    
    eta_delta_plain_open_data(:,:,1) = G4_open_X;
    eta_delta_plain_open_data(:,:,2) = G4_open_Y;
    eta_delta_plain_open_data(:,:,3) = G4_eta_delta_open;
    
    save([obj.DataDir 'eta_delta_plain_closed_data'],'eta_delta_plain_closed_data')
    save([obj.DataDir 'eta_delta_plain_open_data'],'eta_delta_plain_open_data')
    
    %read the data from image G5
    G5_6_data = xlsread(file,'G5','','basic');
    
    G5_6_delta_f = G5_6_data(1,1:7);
    G5_6_eta_delta = G5_6_data(2:5,1:7);
    
    eta_delta_simplehinged_data(1,:) = G5_6_delta_f;
    eta_delta_simplehinged_data(2,:) = G5_6_eta_delta(1,:);
    eta_delta_1s_fowler_data(1,:) = G5_6_delta_f(1:5);
    eta_delta_1s_fowler_data(2,:) = G5_6_eta_delta(2,1:5);
    eta_delta_doubleslottedauxflap_data(1,:) = G5_6_delta_f(1:6);
    eta_delta_doubleslottedauxflap_data(2,:) = G5_6_eta_delta(3,1:6);
    eta_delta_doubleslottedfixedvane_data(1,:) = G5_6_delta_f;
    eta_delta_doubleslottedfixedvane_data(2,:) = G5_6_eta_delta(4,:);
    
    save([obj.DataDir 'eta_delta_simplehinged_data'],'eta_delta_simplehinged_data')
    save([obj.DataDir 'eta_delta_1s_fowler_data'],'eta_delta_1s_fowler_data')
    save([obj.DataDir 'eta_delta_doubleslottedauxflap_data'],'eta_delta_doubleslottedauxflap_data')
    save([obj.DataDir 'eta_delta_doubleslottedfixedvane_data'],'eta_delta_doubleslottedfixedvane_data')
    
    
    %Read the data from image G11
    G11_data = xlsread(file,'G11','','basic');
    
    %split in flapspan/wingspan, taperratio and mu3
    G11_AR = G11_data(1,2:8);
    G11_alpha_delta_cl = G11_data(2:9,1);
    G11_Kc = G11_data(2:9,2:8);
    
    %construct a meshgrid with flapspan/wingspan and taperratio
    [X,Y] = meshgrid(G11_AR,G11_alpha_delta_cl);
    
    Kc_data(:,:,1) = X;
    Kc_data(:,:,2) = Y;
    Kc_data(:,:,3) = G11_Kc;
    
    
    save([obj.DataDir 'Kc_data'],'Kc_data')
    
    
    %Read the data from image G12
    G12_data = xlsread(file,'G12','','basic');
    
    %split in flapspan/wingspan, taperratio and mu3
    G12_bfb = G12_data(1,2:7);
    G12_taperratio = G12_data(2:4,1);
    G12_Kb = G12_data(2:4,2:7);
    
    %construct a meshgrid with flapspan/wingspan and taperratio
    [X,Y] = meshgrid(G12_bfb,G12_taperratio);
    
    Kb_data(:,:,1) = X;
    Kb_data(:,:,2) = Y;
    Kb_data(:,:,3) = G12_Kb;
    
    save([obj.DataDir 'Kb_data'],'Kb_data')

    
    %read the data from image G15
    G15_data = xlsread(file,'G15','','basic');
    
    G15_cfc= G15_data(1,2:8);
    G15_plainsplit_delta_f = G15_data(2:6,1);
    G15_plainsplit_mu1 = G15_data(2:6,2:8);
    
    %construct a meshgrid with delta_f and thickness-to-chord
    [X,Y] = meshgrid(G15_cfc,G15_plainsplit_delta_f);
    mu1_plain_split_data(:,:,1) = X;
    mu1_plain_split_data(:,:,2) = Y;
    mu1_plain_split_data(:,:,3) = G15_plainsplit_mu1;
    
    
    G15_slotted_cfc = G15_data(1,3:8);
    G15_slotted_mu1 = G15_data(7,3:8);
    mu1_slotted_data(1,:) = G15_slotted_cfc;
    mu1_slotted_data(2,:) = G15_slotted_mu1;
    
    save([obj.DataDir 'mu1_plain_split_data'],'mu1_plain_split_data')
    save([obj.DataDir 'mu1_slotted_data'],'mu1_slotted_data')
    
    
    %Read the data from image G16
    G16_data = xlsread(file,'G16','','basic');
    
    %split in flapspan/wingspan, taperratio and mu2
    G16_fsows = G16_data(1,2:11);
    G16_taperratio = G16_data(2:7,1);
    G16_mu2 = G16_data(2:7,2:11);
    
    %construct a meshgrid with flapspan/wingspan and taperratio
    [X,Y] = meshgrid(G16_fsows,G16_taperratio);
    
    mu2_data(:,:,1) = X;
    mu2_data(:,:,2) = Y;
    mu2_data(:,:,3) = G16_mu2;
    
    save([obj.DataDir 'mu2_data'],'mu2_data')
    

    %Read the data from image G16
    G17_data = xlsread(file,'G17','','basic');
    
    %split in flapspan/wingspan, taperratio and mu3
    G17_fsows = G17_data(1,2:6);
    G17_taperratio = G17_data(2:7,1);
    G17_mu3 = G17_data(2:7,2:6);
    
    %construct a meshgrid with flapspan/wingspan and taperratio
    [X,Y] = meshgrid(G17_fsows,G17_taperratio);
    
    mu3_data(:,:,1) = X;
    mu3_data(:,:,2) = Y;
    mu3_data(:,:,3) = G17_mu3;
    
 
    save([obj.DataDir 'mu3_data'],'mu3_data')

    %Read the data from image G20
    G20_data = xlsread(file,'G20','','basic');
    
    %split in flapspan/wingspan, taperratio and mu3
    G20_delta_f = G20_data(1,1:18);
    
    Kd_plain_data(1,:) = G20_delta_f;
    Kd_plain_data(2,:) = G20_data(2,:);
    
    Kd_1s_fowler_data(1,:) = G20_delta_f(1:14);
    Kd_1s_fowler_data(2,:) = G20_data(3,1:14);
    
    Kd_singleslotted_data(1,:) = G20_delta_f;
    Kd_singleslotted_data(2,:) = G20_data(4,:);
    
    Kd_doubleslotted_data(1,:) = G20_delta_f;
    Kd_doubleslotted_data(2,:) = G20_data(5,:);
    
    save([obj.DataDir 'Kd_plain_data'],'Kd_plain_data')
    save([obj.DataDir 'Kd_1s_fowler_data'],'Kd_1s_fowler_data')
    save([obj.DataDir 'Kd_singleslotted_data'],'Kd_singleslotted_data')
    save([obj.DataDir 'Kd_doubleslotted_data'],'Kd_doubleslotted_data')
    
    
    %Read the data from image G21
    G21_data = xlsread(file,'G21','','basic');
    
    %split in flapspan/wingspan, taperratio and mu3
    G21_delta_f = G21_data(1,2:13);
    G21_cfc = G21_data(2:5,1);
    G21_Fdelta = G21_data(2:5,2:13);
    
    %construct a meshgrid with flapspan/wingspan and taperratio
    [X,Y] = meshgrid(G21_delta_f,G21_cfc);
    
    Fdelta_data(:,:,1) = X;
    Fdelta_data(:,:,2) = Y;
    Fdelta_data(:,:,3) = G21_Fdelta;
    
    save([obj.DataDir 'Fdelta_data'],'Fdelta_data')
    
        %read the data from image G22a
    G22a_data = xlsread(file,'G22a','','basic');
    G22a_bfb = G22a_data(2,2:12);
    G22a_taper = G22a_data(3:6,1);
    G22a_A = [G22a_data(1,1) G22a_data(8,1)];
    v(:,:,1) = G22a_data(3:6,2:12);
    
    v(:,:,2) = G22a_data(10:13,2:12);
    
    [X,Y,Z] = meshgrid(G22a_bfb,G22a_taper,G22a_A);
    
    v_data(:,:,:,1) = X;
    v_data(:,:,:,2) = Y;
    v_data(:,:,:,3) = Z;
    v_data(:,:,:,4) = v;
    
    save([obj.DataDir 'v_data'],'v_data')
    
    
    %%read the data from image G22b
    G22b_data = xlsread(file,'G22b','','basic');
    G22b_bfb = G22b_data(2,2:12);
    G22b_taper = G22b_data(3:6,1);
    G22b_A = [G22b_data(1,1) G22b_data(8,1)];
    w(:,:,1) = G22b_data(3:6,2:12);
    
    w(:,:,2) = G22b_data(10:13,2:12);
    
    [X,Y,Z] = meshgrid(G22b_bfb,G22b_taper,G22b_A);
    
    w_data(:,:,:,1) = X;
    w_data(:,:,:,2) = Y;
    w_data(:,:,:,3) = Z;
    w_data(:,:,:,4) = w;
    
    save([obj.DataDir 'w_data'],'w_data')
    
    
    %Read the data from image F1
    F1_data = xlsread(file,'F1','','basic');
    F1_lambda_beta = F1_data(2,2:8);
    F1_beta_A =F1_data(3:6,1);
    F1_lambda = [F1_data(1,1) F1_data(1,10) F1_data(8,1) F1_data(8,10)];
    delta_v(:,:,1) = F1_data(3:6,2:8);
    delta_v(:,:,2) = F1_data(3:6,11:17);
    delta_v(:,:,3) = F1_data(10:13,2:8);
    delta_v(:,:,4) = F1_data(10:13,11:17);
    [X,Y,Z] = meshgrid(F1_lambda_beta,F1_beta_A,F1_lambda);
    
    
    delta_v_data(:,:,:,1) = X;
    delta_v_data(:,:,:,2) = Y;
    delta_v_data(:,:,:,3) = Z;
    delta_v_data(:,:,:,4) = log10(delta_v);
    
    % inter = 10^interp3(delta_v_data(:,:,:,1),delta_v_data(:,:,:,2),delta_v_data(:,:,:,3),...
    %     delta_v_data(:,:,:,4),25,7.9,0.19,'spline')
    
    save([obj.DataDir 'delta_v_data'],'delta_v_data')
    

    %Read the data from image F2
    F2_data = xlsread(file,'F2','','basic');
    F2_lambda_beta = F2_data(2,2:8);
    F2_taper = F2_data(3:6,1);
    F2_beta_A = [F2_data(1,1) F2_data(1,10) F2_data(8,1) F2_data(8,10)];
    C01(:,:,1) = F2_data(3:6,2:8);
    C01(:,:,2) = F2_data(3:6,11:17);
    C01(:,:,3) = F2_data(10:13,2:8);
    C01(:,:,4) = F2_data(10:13,11:17);
    [X,Y,Z] = meshgrid(F2_lambda_beta,F2_taper,F2_beta_A);
    
    beta_C01_data(:,:,:,1) = X;
    beta_C01_data(:,:,:,2) = Y;
    beta_C01_data(:,:,:,3) = Z;
    beta_C01_data(:,:,:,4) = C01;
    
    
    save([obj.DataDir 'beta_C01_data'],'beta_C01_data')
    

    %Read the data from image F3
    F3_data = xlsread(file,'F3','','basic');
    F3_lambda_beta = F3_data(2,2:8);
    F3_taper = F3_data(3:6,1);
    F3_beta_A = [F3_data(1,1) F3_data(1,10) F3_data(8,1) F3_data(8,10)];
    C11(:,:,1) = F3_data(3:6,2:8);
    C11(:,:,2) = F3_data(3:6,11:17);
    C11(:,:,3) = F3_data(10:13,2:8);
    C11(:,:,4) = F3_data(10:13,11:17);
    [X,Y,Z] = meshgrid(F3_lambda_beta,F3_taper,F3_beta_A);
    
    beta_C11_data(:,:,:,1) = X;
    beta_C11_data(:,:,:,2) = Y;
    beta_C11_data(:,:,:,3) = Z;
    beta_C11_data(:,:,:,4) = C11;
    
    save([obj.DataDir 'beta_C11_data'],'beta_C11_data')
    
    
    %Read the data from image F11
    F11_data = xlsread(file,'F11','','basic');
    CD_A_CD_b_ref = F11_data(:,2:end);
    
    save([obj.DataDir 'CD_A_CD_b_ref'],'CD_A_CD_b_ref')
    
    
    %Read the data from image F17
    F17_data = xlsread(file,'F17','','basic');
    F17_r_dg = F17_data(1,2:7);
    F17_FPR =F17_data(2:5,1);
    F17_CD_beta_p = F17_data(2:5,2:7);
    
    
    [X,Y] = meshgrid(F17_r_dg,F17_FPR);
    
    CD_beta_p_data(:,:,1) = X;
    CD_beta_p_data(:,:,2) = Y;
    CD_beta_p_data(:,:,3) = F17_CD_beta_p;
    
    save([obj.DataDir 'CD_beta_p_data'],'CD_beta_p_data')
        
end

end

