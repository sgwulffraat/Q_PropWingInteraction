function Thickness = sizeSkin(obj, Thickness, Loadcases)
%SIZESKIN Optimization to determine the minimum weight of the stiffened
%curved skin
%   Based on the method described in NASA SP 8007 and 
%   Buckling of Bars, Plates, and Shells by Robert M. Jones and 
%   extended local buckling analysis of:
%       Timoshenko, S. P. and Gere, J. M., Theory of Elastic Stability, Dover Publications, Incorporated, 2012.
%       Shama, M., Buckling of Ship Structures, Springer, 2012.

Sections = obj.Sections;

%% Aircraft properties

%PanelLength = obj.ModuleInput.FuselageFrameSpacing;
r1 = Sections.r1';
r2 = Sections.r2';
r3 = Sections.r3';
r1CenterSections = obj.AvgValues(r1);
r2CenterSections = obj.AvgValues(r2);
r3CenterSections = obj.AvgValues(r3);

a1CenterSections = obj.AvgValues(Sections.a1)';
a2CenterSections = obj.AvgValues(Sections.a2)';
a3CenterSections = obj.AvgValues(Sections.a3)';

AllRadii = [r1CenterSections r2CenterSections r3CenterSections];
AllAngles = [a1CenterSections a2CenterSections a3CenterSections];

%% Material properties
material = obj.SkinMaterial;
matName = material.Name;

NOF = obj.Aircraft.Requirements.NumberOfFlights;

% Number of sections
N = numel(Sections.x0)-1;
Lengths = diff(Sections.x0);

% Write all load cases to cell
            % Maximum loads
AllCaseLongMax = {Loadcases.Arc1.Long.MaxLineload,...
                  Loadcases.Arc2.Long.MaxLineload,...
                  Loadcases.Arc3.Long.MaxLineload};
AllCaseHoopMax = {Loadcases.Arc1.Hoop.MaxLineload,...
                  Loadcases.Arc2.Hoop.MaxLineload,...
                  Loadcases.Arc3.Hoop.MaxLineload};
AllCaseShearMax = {Loadcases.Arc1.Shear.MaxShearflow,...
                   Loadcases.Arc2.Shear.MaxShearflow,...
                   Loadcases.Arc3.Shear.MaxShearflow};

fminoptions = optimset('Display', 'none','Algorithm','sqp','MaxFunEvals',1000,'TolX',1e-6,'TolFun',1e-5,'TolCon',1e-4) ;

t_gage = obj.ModuleInput.MinimumGageThickness;

lb = zeros(1,4);
ub = zeros(1,4);
% lower bound settings
lb(1) = t_gage;
lb(2) = 0.1e-3;
lb(3)   = 6e-2;
lb(4)   = 1e-3;

% upper bound settings
ub(1) = 20e-2;
ub(2) = 20e-2;
ub(3)   = 1;
ub(4)   = 50e-2;

metalfun = @obj.FailureForMetalSkin;

Eskin = Thickness.Composite.SkinModulus;
Estringer = Thickness.Composite.StringerModulus;

%fprintf('Amount of skin panels to be analyzed: %d\n', N*3)
%Stringers.createOptWorkspace_v2(); % Only necessary for composites
%Plates.createOptWorkspace_plate();
if strcmp(matName,'Carbon-fiber-reinforced polymer')
    networks = struct;
    load('Opt_Settings/plate_model');
    networks.plateW = netW;
    networks.platet = netThick;
    networks.plateE = netE;
    networks.scalingplate = scaling;
    load('Opt_Settings/stringer_model');
    networks.stringerW = netW;
    networks.stringerEA = netEA;
    networks.stringerA = netA;
    networks.scalingstringer = scaling;
else
    networks = 0; % for parfor loop, otherwise it will fail for metal
end

pres = obj.Loads.DifferentialPressure.Cruise; % includes safety factor
for k = 1:3 % for arc 1, 2 and 3
    % Select the load cases for the k-th arc
    CaseLongMax = AllCaseLongMax{k};
    CaseHoopMax = AllCaseHoopMax{k};
    CaseShearMax= AllCaseShearMax{k};
    
    skin = Thickness.(['Arc' int2str(k)]).Skin;
    stringer = Thickness.(['Arc' int2str(k)]).Stringer;
    pitch = Thickness.(['Arc' int2str(k)]).p;
    width = Thickness.(['Arc' int2str(k)]).w;
    
    weight = Thickness.Composite.SkinWeight;
    stringweight = Thickness.Composite.StringerWeight;
    
    parfor i=1:N %parfor
        PanelLength = Lengths(i);
        % Load cases
        IterationCaseLongMax   = CaseLongMax( i,:);
        IterationCaseHoopMax   = CaseHoopMax( i,:);
        IterationCaseShearMax  = CaseShearMax(i,:);
        
        Radius = AllRadii(i,k);
        Angle = AllAngles(i,k);

        % Anonymous nonlcon function calculating the failure modes
        % x(1) = tsk, x(2) = tst, x(3) = p, x(4..) = w
        if strcmp(matName,'Carbon-fiber-reinforced polymer')
%             fprintf('Generating panel %d of arc %d\n',i,k)
            a = PanelLength;
            b = Radius*Angle;

            loads = struct;
            loads.NxComp = IterationCaseLongMax;
            loads.NxComp(IterationCaseLongMax > 0) = 0;
            loads.NxTens = IterationCaseLongMax;
            loads.NxTens(IterationCaseLongMax < 0) = 0;
            
            loads.Nxy = abs(IterationCaseShearMax);
            
            loads.Hoop = IterationCaseHoopMax;
            
            loads.p = pres;
            
            if k == 1 || k == 3
                b = b*2; % twice the panel width
            end
           [ minw, newpitch, smeared_thickness, stiffener_E, skin_E, skin_t, TotSkinWeight, TotStringWeight ] =...
               FuselageWeightEstimation.GenerateStiffenedPanel( loads, a, b, networks );

            skin(i) = skin_t;
            stringer(i) = smeared_thickness;
            pitch(i) = newpitch;
            
            if k == 2
                weight(i,k) = 2*TotSkinWeight; % two side arcs
                stringweight(i,k) = 2*TotStringWeight;
            else
                weight(i,k) = TotSkinWeight;
                stringweight(i,k) = TotStringWeight;
            end
            Eskin(i,k) = skin_E;
            Estringer(i,k) = stiffener_E;
        else
            tsk = skin(i);
            tstr_smear = stringer(i);
            p = pitch(i);
            w = width(i);

            tstr = tstr_smear*(p+w)/(3*w);

            x0 = [tsk, tstr, p, w]; % Used as scaling vector
            
            confun = @(x)metalfun( x(1),x(2),x(3),x(4),PanelLength,material,...
                IterationCaseLongMax*1.5,IterationCaseHoopMax*1.5,IterationCaseShearMax*1.5,Radius,NOF,x0);
        
            objfun = @(x)ObjectiveThickness(x(1),x(2),x(3),x(4),x0);
        
            optim_x = fmincon(objfun,ones(size(x0)),[],[],[],[],lb./x0,ub./x0,confun,fminoptions);

            optim_x = optim_x.*x0;

            % Does this assume a hat-stiffener?
            tstr_smear_optim = optim_x(2)*(3*optim_x(4))/(optim_x(3)+optim_x(4));

            skin(i) = optim_x(1);
            stringer(i) = tstr_smear_optim;
            pitch(i) = optim_x(3);
            width(i) = optim_x(4);
        end
    end
    
    Thickness.(['Arc' int2str(k)]).Skin = skin;
    Thickness.(['Arc' int2str(k)]).Stringer = stringer;
    Thickness.(['Arc' int2str(k)]).p = pitch;
    Thickness.(['Arc' int2str(k)]).w = width; % Only metal
    
    Thickness.Composite.SkinModulus(:,k) = Eskin(:,k);
    Thickness.Composite.StringerModulus(:,k) = Estringer(:,k);
    Thickness.Composite.SkinWeight(:,k) = weight(:,k);
    Thickness.Composite.StringerWeight(:,k) = stringweight(:,k);
end

end

function t_smeared = ObjectiveThickness(tsk,tst,p,w, x0)
    A_smeared = 3*(w*x0(4))*(tst*x0(2));
    t_smeared = A_smeared/((p*x0(3))+(w*x0(4))) + (tsk*x0(1));
end

function [c, ceq] = CheckForFailureComposite(tsk,tst,p,w,PanelLength,material,MaxCaseLong,MaxCaseHoop,MaxCaseShear, x0)

ceq = 0;

tsk = tsk*x0(1);
tst = tst*x0(2);
p = p*x0(3);
w = w*x0(4);
L = PanelLength;

%% Material Properties
G12 = material.ShearModulus*0.8*0.65*0.8;
E1 = material.YoungModulus*0.8*0.65*0.8;
E2 = material.YoungModulus*0.8*0.65*0.8;
v12 = material.PoissonRatio*0.8*0.65*0.8;
v21 = material.PoissonRatio*0.8*0.65*0.8;


%% Geometrical properties of panel
A_str = 3*w*tst;
t_smeared = A_str/(p+w) + tsk;

I_str = 1/12*w*tst^3+(1+2/3)*tst*w^3;
I_sk = 1/12*(p+w)*tsk^3;
J_str = w*tst^3;

EA_stiff = E1*A_str; % Assuming stiffener has same E-modulus as skin in long. direction
EI_stiff = E1*I_str; % Assuming stiffener has same E-modulus as skin in long. direction
EI_skin = E1*I_sk;
EI_panel = EI_stiff + EI_skin;
EA_skin = E1*(p+w)*tsk;
GJ_stiff = 0;%G12*J_str; % Assuming stiffener has same G-modulus as skin

%% Compute Stress-Strain relation
Q11 = E1/(1-v12*v21);
Q22 = E2/(1-v12*v21);
Q12 = v12*E2/(1-v12*v21);
Q66 = G12;

%% Skin properties
A11_skin = Q11*tsk;
A22_skin = Q22*tsk;
A12_skin = Q12*tsk;
A66_skin = Q66*tsk;

D11_skin = (1/3)*Q11*tsk^3;
D22_skin = (1/3)*Q22*tsk^3;
D12_skin = (1/3)*Q12*tsk^3;
D66_skin = (1/3)*Q66*tsk^3;

%% Make equivalent stiffness matrices
A11_stiff = EA_stiff/(p+w);
A11_eq = A11_skin + EA_stiff/p;
A12_eq = A12_skin;
A22_eq = A22_skin;
A66_eq = A66_skin;

D11_eq = D11_skin + EI_stiff/p;
D12_eq = D12_skin;
D22_eq = D22_skin;
D66_eq = D66_skin + GJ_stiff/(2*p);

%% Applied loads
Compr_load = (MaxCaseLong<0).*MaxCaseLong;
sigma1 = Compr_load/t_smeared;
tau12 = MaxCaseShear/tsk;
sigma2 = MaxCaseHoop./tsk;

%% Material Failure - Tsai-Hill

X = material.CompressiveYieldStrength*0.8*0.65*0.8;
Y = material.CompressiveYieldStrength*0.8*0.65*0.8;
S = material.ShearStrength*0.8*0.65*0.8;
TH = sigma1.^2/X^2 - sigma1.*sigma2/(X*Y) + sigma2.^2/Y^2 + tau12.^2/S^2;

%% Buckling Failure (from Kassapoglou)
AR = L/(p+w);
AR_bar = L/p;

m_star = (D22_eq/(D11_eq+EI_panel/p))^(1/4)*(L/(p+w));
m1 = floor(m_star);
m2 = m1 + 1;
k_star = (D22_eq/D11_eq)^(1/4)*L/p;
k1 = floor(k_star);
k2 = k1 + 1;
Npanel1 = pi^2/L^2*(D11_eq*m1^2+2*(D12_eq+2*D66_eq)*AR^2+D22_eq*AR^4/m1^2);
Npanel2 = pi^2/L^2*(D11_eq*m2^2+2*(D12_eq+2*D66_eq)*AR^2+D22_eq*AR^4/m2^2);

Npanel_buck = min(Npanel1, Npanel2);

Px = Compr_load*(p+w);
Pcr = pi^2/L*(D11_skin+2*(D12_skin+2*D66_skin)+D22_skin)/(1+A12_skin/A11_skin);
b_eff = L./(2+1.3.*(1-Pcr./Px));
b_eff(isnan(b_eff)) = 0;
Fskin = 2*A11_skin*b_eff/(2*A11_skin*b_eff+EA_skin)*Px;
Fstiff = EA_stiff./(2*A11_stiff*b_eff+EA_stiff).*Px;

Fstiff_buck = pi^2*EI_stiff/L^2;
Fskin_buck1 = (p+w)*pi^2/L^2*(D11_skin*k1^2+2*(D12_skin+2*D66_skin)*AR_bar^2 + D22_skin*AR_bar^4/k1^2);
Fskin_buck2 = (p+w)*pi^2/L^2*(D11_skin*k2^2+2*(D12_skin+2*D66_skin)*AR_bar^2 + D22_skin*AR_bar^4/k2^2);
Fskin_buck = min(Fskin_buck1, Fskin_buck2);

K = (2*D66_eq+D12_eq)/sqrt(D11_eq*D22_eq);

if K <= 1
    Nxycr = 4/L^2*nthroot(D11_eq*D22_eq^3, 4)*(15.07+7.08*K);
else
    Nxycr = 4/L^2*nthroot(D22_eq*(D12_eq+2*D66_eq), 4)*(18.59+3.56/K);
end

c = [TH-1 Fails(Fskin,Fskin_buck) Fails(Fstiff,Fstiff_buck) Fails(Compr_load,Npanel_buck)];
end


function YieldStress = vonMises(Stress1,Stress2,Stress12)
% Plane stress vos Mises yield criterion
    try
        YieldStress = sqrt(Stress1.^2 - Stress1.*Stress2 + Stress2.^2 + 3*Stress12.^2);
    catch
        disp('Something went wrong in Von Mises Yield Stress calculation');
    end
end

function c = Fails(a,b)
% compare values, if a<b c<0, if a=b c=0, if a>b c>0
    c = (a-b)./b;
end