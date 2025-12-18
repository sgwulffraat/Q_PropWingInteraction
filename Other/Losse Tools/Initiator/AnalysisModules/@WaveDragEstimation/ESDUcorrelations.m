function out=ESDUcorrelations(in,Lambda_000,Lambda_025,Lambda_050,tc,AR,X_Rc,M_od2d,obj,corr)
switch corr
    % Drag rise boundary
    % ESDU 78009, section 3.1
    case 'C_LD'
        C_LD2d=in;
        k_L=0.85;                           % ESDU 78009, section 7.2.1
        Lambda_eL=Lambda_025;               % ESDU 78009, section 7.2.2
        C_LD3d=k_L.*C_LD2d.*cosd(Lambda_eL)^2;
        out=C_LD3d;
    case 'M'
        M_D2d=in;
        Lambda_eM=Lambda_efun(tc,X_Rc,Lambda_000,Lambda_050);
        WingLocation=obj.Aircraft.ConfigurationParameters.WingLocation;
        DeltaM_b=DeltaM_bfun(AR,WingLocation);
        DeltaM_d=DeltaM_dfun(Lambda_050);
        M_D3d=M_D2d.*1./cosd(Lambda_eM)-(DeltaM_b+DeltaM_d);
        out=M_D3d;
    case 'DeltaC_D'
        DeltaC_D2d=in;
        k_w=1;                              % ESDU 78009, section 7.2.4
        Lambda_ew=Lambda_050;               % ESDU 78009, section 7.2.2
        DeltaC_D3d=k_w.*DeltaC_D2d.*cosd(Lambda_ew)^3;
        out=DeltaC_D3d;
    case 'dC_D2ddM_2d'
        dC_D2ddM_2d=in;
        k_w=1;                              % ESDU 78009, section 7.2.4
        Lambda_ew=Lambda_050;               % ESDU 78009, section 7.2.2
        dC_D3ddM_3d=k_w.*dC_D2ddM_2d.*cosd(Lambda_ew)^4;
        out=dC_D3ddM_3d;
    case 'dC_D3ddM_3d'
        dC_D3ddM_3d=in;
        k_w=1;                              % ESDU 78009, section 7.2.4
        Lambda_ew=Lambda_050;               % ESDU 78009, section 7.2.2
        dC_D2ddM_2d=dC_D3ddM_3d./(k_w.*cosd(Lambda_ew)^4);
        out=dC_D2ddM_2d;
        
        % Variation of wave drag coefficient
        % ESDU 78009, section 3.2
    case 'C_Dw'
        C_Dw2d=in;
        k_w=1;                              % ESDU 78009, section 7.2.4
        Lambda_ew=Lambda_050;               % ESDU 78009, section 7.2.2
        C_Dw3d=k_w.*C_Dw2d.*cosd(Lambda_ew)^2;
        out=C_Dw3d;
    case 'M_2d'
        M_2d=in;
        Lambda_ew=Lambda_050;               % ESDU 78009, section 7.2.2
        Lambda_eM=Lambda_efun(tc,X_Rc,Lambda_000,Lambda_050);
        WingLocation=obj.Aircraft.ConfigurationParameters.WingLocation;
        DeltaM_b=DeltaM_bfun(AR,WingLocation);
        DeltaM_d=DeltaM_dfun(Lambda_050);
        M_3d=M_od2d.*1./cosd(Lambda_eM)+(M_2d-M_od2d).*1./cosd(Lambda_ew)-(DeltaM_b+DeltaM_d);
        out=M_3d;
    case 'C_L'
        C_L2d=in;
        k_L=0.85;                           % ESDU 78009, section 7.2.1
        Lambda_eL=Lambda_025;               % ESDU 78009, section 7.2.2
        C_L3d=k_L.*C_L2d.*cosd(Lambda_eL)^2;
        out=C_L3d;
end
end

function DeltaM_d=DeltaM_dfun(Lambda_050)
% ESDU 78009, section 7.2.4
x1=[0 20 35 40];
x2=[0 0 0.03 0.04];

DeltaM_d=interp1(x1,x2,Lambda_050,'linear','extrap');
end

function DeltaM_b=DeltaM_bfun(AR,WingLocation)
% ESDU 78009, section 7.2.3
x1=[1 5 20];
x2=[0.020 0.015 0.010];

DeltaM_b=interp1(x1,x2,AR,'linear','extrap');
if strcmp(WingLocation,'Low')
    DeltaM_b=DeltaM_b+0.005;
elseif strcmp(WingLocation,'High')
    DeltaM_b=DeltaM_b-0.005;
end
end

function Lambda_e=Lambda_efun(tc,X_Rc,Lambda_000,Lambda_050)
% ESDU 72027, section 3, figures 1, 2 and 3
filepath=mfilename('fullpath');
filepath=strcat(filepath(1:end-16),'InputFiles');
load(fullfile(filepath,'ESDU72027.mat'));

% from figure 1 obtain f1=[(x/c)bar_e - Delta(x/c)bar_e]
f1=interpn(ESDU72027F1.x1,ESDU72027F1.x2,ESDU72027F1.x3,X_Rc,Lambda_050,'spline',NaN);

% from figure 2 obtain f2=Delta(x/c)bar_e
% (figure is not defined in the whole inputs range, warning is set temporarily off)
warning('off','MATLAB:interpn:NaNstrip');
f2=interpn(ESDU72027F2.x1,ESDU72027F2.x2,ESDU72027F2.x3,Lambda_050,Lambda_000-Lambda_050,'spline');
warning('on','MATLAB:interpn:NaNstrip')

xcbar_e=f1-f2;
Lambdabar_e=atand(tand(Lambda_000)-2*(tand(Lambda_000)-tand(Lambda_050))*xcbar_e);
difLambda=Lambda_000-Lambda_050;
if difLambda > 15
    difLambda=15;
elseif difLambda < 5
    difLambda=5;
end
% from figure 3 obtain DeltaLambda_e
DeltaLambda_e=interpn(ESDU72027F3.x1,ESDU72027F3.x2,ESDU72027F3.x3,ESDU72027F3.x4,difLambda,tc,X_Rc,'spline',NaN);

Lambda_e=Lambdabar_e+DeltaLambda_e;
end