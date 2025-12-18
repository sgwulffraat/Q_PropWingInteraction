function [ c, ceq ] = FailureForMetalSkin( tsk,tst,p,w,PanelLength,material,MaxCaseLong,MaxCaseHoop,MaxCaseShear, Radius, NOF, x0 )
    ceq = 0;
    tsk = tsk*x0(1);
    tst = tst*x0(2);
    p = p*x0(3);
    w = w*x0(4);

    mat.Emod = material.YoungModulus;
    mat.nu = material.PoissonRatio;
    mat.YieldStrength = material.getStrength(NOF);
    stiffner_type = 'z-simple-optim';

    % load the shape
    shape = Shape(stiffner_type,p,w,tsk,tst);
    % calculate section properties
    section = Section(shape,mat,PanelLength,p+w);

    % Critical buckling stress and lineload
    [s_buck_global,s_buck_local] = Buckling(shape,section,mat,Radius,false);

    % von Mises stress acting in the arc
    s_MaxVonMises = vonMises(MaxCaseLong./section.t_long,MaxCaseHoop./tsk,MaxCaseShear./section.t_long);

    % Compare the von Mises stresses with the yield stress of the materail
    MaxYieldCheck = Fails(s_MaxVonMises,mat.YieldStrength); 

    % Compressive stresses in the longitudinal direction
    s_MaxLongComp = (MaxCaseLong<0).*MaxCaseLong./section.t_long; 

    % Compare stresses applied to the panel with the critical buckling stress of the
    % panel
    sizeMaxCase = size(MaxCaseLong);
    GlobalBuckCheck  = Fails(-s_MaxLongComp,-repmat(s_buck_global,1,sizeMaxCase(2)));
    LocalBuckCheck   = Fails(-s_MaxLongComp,-repmat(min(s_buck_local),sizeMaxCase));

    c = [MaxYieldCheck GlobalBuckCheck LocalBuckCheck];
    
    if any(isnan(c)) || any(isinf(c))
        error('Problem!')
    end
end

% function tsmeared = ObjectiveThickness(tsk,tst,p,w,PanelLength,material,stiffner_type)
% % load the shape
% shape = Shape(stiffner_type,p,w,tsk,tst);
% % calculate section properties
% section = Section(shape,material,PanelLength,p);
% 
% % get the smeared thickness of the panel
% tsmeared = section.t_long;
% end

function YieldStress = vonMises(Stress1,Stress2,Stress12)
% Plane stress vos Mises yield criterion
try
YieldStress = sqrt(Stress1.^2 - Stress1.*Stress2 + Stress2.^2 + 3*Stress12.^2);
catch
    disp('');
end
end

function shape = Shape(section_name,p,w,tsk,tst)
switch section_name
    case 'z'
        if length(w)~=4
            error('Requires w to have a vector length of 4 for z-stiffener');
        end
        shape.Nodes =  [0           0;
                        p-w(1)      0;
                        p           0;
                        p-w(1)      w(2);
                        p-w(1)-w(3) w(2);
                        p-w(1)-w(3) w(2)-w(4)];
        shape.Strips = [1 2; 2 3; 2 4; 4 5; 5 6];           % Elements to which each strip is connected
        shape.Edges = [3; 3; 1; 1; 4];                      % 1 both ss; 2 one ss, one clamped; 3 both clamped; 4 one ss, one free; 5 one clamped one free
%         shape.Edges = [3; 1; 3; 3; 4];                      % 1 both ss; 2 one ss, one clamped; 3 both clamped; 4 one ss, one free; 5 one clamped one free
        shape.t= [tsk; tsk+tst; tst; tst; tst];             % Thickness
        shape.Amatrix = [0 0 -1 1.5 0 0 0;   % 1.5*w1-p <0  % Inequality matrix with b=<0> and design vector x = <tsk,tst,p,w>
                         0 0 0 0 -1 0 1;     % w4<w2<0
                         0 0 -1 0 0 1 0];    % w3<p <0
        shape.bvector =[0;0;0];
    case 'z-simple'
        if length(w)~=1
            error('Requires w to have a vector length of 1 for z-stiffener');
        end
        shape.Nodes =  [0           0;
                        p-w(1)      0;
                        p           0;
                        p-w(1)      2.5*w(1);
                        p-w(1)-w(1) 2.5*w(1);
                        p-w(1)-w(1) 2.5*w(1)-w(1)/3;];
        shape.Strips = [1 2; 2 3; 2 4; 4 5; 5 6];           % Elements to which each strip is connected
        shape.Edges = [3; 3; 1; 1; 4];                      % 1 both ss; 2 one ss, one clamped; 3 both clamped; 4 one ss, one free; 5 one clamped one free
%         shape.Edges = [3; 1; 3; 3; 4];                      % 1 both ss; 2 one ss, one clamped; 3 both clamped; 4 one ss, one free; 5 one clamped one free
        shape.t= [tsk; tsk+tst; tst; tst; tst];             % Thickness
        shape.Amatrix = [0 0 -1 1.5];   % 1.5*w1-p <0  % Inequality matrix with b=<0> and design vector x = <tsk,tst,p,w>
        shape.bvector =[0];
    case 'z-simple-optim'
        if length(w)~=1
            error('Requires w to have a vector length of 1 for z-stiffener');
        end
        shape.Nodes =  [0                0;
                        p-w(1)           0;
                        p                0;
                        p-w(1)           2.1*w(1);
                        p-w(1)-0.65*w(1) 2.1*w(1);
                        p-w(1)-0.65*w(1) 2.1*w(1)-0.26*w(1);];
        shape.Strips = [1 2; 2 3; 2 4; 4 5; 5 6];           % Elements to which each strip is connected
        shape.Edges = [3; 1; 1; 1; 4];                      % 1 both ss; 2 one ss, one clamped; 3 both clamped; 4 one ss, one free; 5 one clamped one free
        shape.t= [tsk; tsk+tst; tst; tst; tst];             % Thickness
        shape.Amatrix = [0 0 -1 1.5];   % 1.5*w1-p <0  % Inequality matrix with b=<0> and design vector x = <tsk,tst,p,w>
        shape.bvector =[0];
    case 'hat'
        shape.Nodes =  [0           0;
                        p      0;
                        p           w;
                        p+w     w;
                        p+w      0];
        shape.Strips = [1 2; 2 3; 2 5; 3 4; 4 5];                   % Elements to which each strip is connected
        shape.Edges = [3; 1; 3; 1; 1];                      % 1 both ss; 2 one ss, one clamped; 3 both clamped; 4 one ss, one free; 5 one clamped one free
        shape.t= [tsk; tst; tsk; tst; tst];     % Thickness        
        shape.Amatrix = [0 0 0 0;  % 1.5*w2-p       <0     % Inequality matrix with b=<0> and design vector x = <tsk,tst,p,w>
                         0 0 0 0;    % 2*w1-(p-w2)<0           
                         0 0 0 0];  % 2*w3-w2    <-20e-3
        shape.bvector =[0;0;0];
end
end

function s = Section(shape,mat,PanelLength,PanelWidth)
%% Section properties
s.PL = PanelLength;     % Panel length (Frame spacing)
s.p = PanelWidth;       % Stringer pitch
s.t = shape.t;                                                                  
s.X = [shape.Nodes(shape.Strips(:,1),1) shape.Nodes(shape.Strips(:,2),1)];    % X-position of nodes of strips
s.Y = [shape.Nodes(shape.Strips(:,1),2) shape.Nodes(shape.Strips(:,2),2)];    % Y-position of nodes of strips

s.DX= diff(s.X,1,2);                                    % Difference in X-direction of nodes of elements
s.DY= diff(s.Y,1,2);                                    % Difference in Y-direction of nodes of elements

s.L = sqrt(s.DX.^2+s.DY.^2);                            % Length of the strips
s.A = s.L.*s.t;                                         % Strip area
s.D = mat.Emod.*s.t.^3/(12*(1-mat.nu^2));               % Bending stiffness
s.N = length(s.D);                                      % Number of strips
s.C = mean(s.Y,2);                                      % Centroid of the strips

s.Ahat = sum(s.L.*s.t);                                 % Section area
s.Chat = sum(s.C.*s.A)/sum(s.A);                        % Centroid of the section

% Section inertia
s.t_eq = abs(s.L./s.DY.*s.t);                           % Thickness increased due to the orientation w.r.t. the horizontal axis
s.t_eq(isinf(s.t_eq)) = 0;

if ~all(isnan(s.t_eq))
    s.I = 1/12 * s.t_eq .* abs(s.DY).^3 + 1/12 * s.L .* s.t.^3 .* ~s.DY; % Strip moment of inertia
else
    s.I = nan;
end

s.Ihat = sum(s.I + s.A.*(s.C-s.Chat).^2);               % Section moment of inertia

s.t_I = (12*s.Ihat/s.p)^(1/3); 

s.t_long = s.Ahat/s.p;
end

function [s_global,s_local] = Buckling(shape,section,mat,Radius,nostringer)
% Buckling analysis of the section

N = size(section.X,1);  % Number of strips
p = section.p;          
t = section.t;          
D = section.D;
t_long = section.t_long;

a = section.PL;        
b = section.L;

Ihat = section.Ihat;
Ahat = section.Ahat;

% Material properties
Edges = shape.Edges;
Emod = mat.Emod;
nu   = mat.nu;

% Buckling coefficient for long plates
% s = k pi^2 E / 12 / (1-v^2) / (b / t)^2

constant1 = pi.^2.*Emod/(12*(1-nu^2)).*(t./b).^2;

% Local buckling - Simply supported at both long edges  [naca tn 3781]
k = 4;
s_local_nef_ss = k.*constant1.*(Edges==1);

% Local buckling - One edge clamped, one edge simply supported
k = 5.42;
s_local_nef_clamped_ss =  k.*constant1.*(Edges==2);

% Local buckling - Clamped support at both long edges  [naca tn 3781]
k = 6.98;
s_local_nef_clamped =  k.*constant1.*(Edges==3);

% % Local buckling - One edge free other simply supported [naca tn 3781]
k = 0.43;
s_local_oef_ss = k.*constant1.*(Edges==4);

% % Local buckling - One edge free other clamped [naca tn 3781]
k = 1.28;
s_local_oef_clamped = k.*constant1.*(Edges==5);

s_local = s_local_nef_ss + s_local_nef_clamped_ss + s_local_nef_clamped + s_local_oef_ss + s_local_oef_clamped;

% Ignore free edges
% s_local = min([s_local_all(Edges)]);

% Global buckling using the buckling criteria for cylinders under bending
% from NASA SP 8007 and Buckling of Bars, Plates, and Shells by Jones

% Correlation factor for bending
phi = 1/16 * sqrt(Radius/section.t_long);
gamma = 1 - 0.731* ( 1- exp(-phi));             

% Bratdorf curvature parameter
Z = section.PL^2./Radius/t_long*sqrt(1-mat.nu^2);    

% Cylindrical correction factor
logical1 = gamma.*Z >= sqrt(3)*pi^2/6;
kx1 = 4*sqrt(3)/pi^2*phi.*gamma;
logical2 = gamma.*Z < sqrt(3)*pi^2/6;
kx2 = 1 + 12 * gamma.^2.*Z.^2/pi^4;

kx =  logical1.*kx1 + logical2.*kx2;

% Equivalent plate thickness 
teq = (12*Ihat/p)^(1/3);        
if nostringer
    s_global = kx * pi*Emod/(12*(1-nu^2)).*(t_long/a)^2;
else
    s_global = kx * pi*Emod/(12*(1-nu^2)).*(teq/a)^2;
end

% Buckling failure check
if nostringer
    s_global = -s_global;
    s_local = -s_global;
else
    s_global = -s_global;
    s_local  = -min(s_local);
end

end

function c = Fails(a,b)
% compare values, if a<b c<0, if a=b c=0, if a>b c>0
    c = (a-b)./b;
end

function [c, ceq] = CheckForFailureMetal(tsk,tst,p,w,PanelLength,material,MaxCaseLong,MaxCaseHoop,MaxCaseShear, NOF, x0)

tsk = tsk*x0(1);
tst = tst*x0(2);
p = p*x0(3);
w = w*x0(4);

YieldStrength = material.getStrength(NOF);
nu = material.PoissonRatio;
Emod = material.YoungModulus;


%ceq = a*r/p - ceil(a*r/p); % Make number of stringers integer
ceq = 0;

Compr_load = (MaxCaseLong<0).*MaxCaseLong;

A_smeared = 3*w*tst;

t_smeared = A_smeared/(p+w) + tsk;

Compr_stress = Compr_load/t_smeared;
Shear_stress = MaxCaseShear/tsk;

k_s = 4;
k_t = 5.35;
% Local skin buckling
s_skb = k_s*(pi^2*Emod)/(12*(1-nu^2))*(tsk/p)^2;
tau_skb = k_t*(pi^2*Emod)/(12*(1-nu^2))*(tsk/p)^2;

loc_skin_buck = Compr_stress/s_skb + Shear_stress/tau_skb - 1; % van Tooren page 69

I_str = 1/12*w*tst^3+(1+2/3)*tst*w^3;
I_sk = 1/12*(p+w)*tsk^3;

P_euler = pi^2*(Emod*I_str+Emod*I_sk)/PanelLength^2;

glob_buck = Fails(Compr_load*(p+w), P_euler);

% von Mises stress acting in the arc
s_MaxVonMises = vonMises(Compr_stress,MaxCaseHoop/tsk,Shear_stress);

% Compare the von Mises stresses with the yield stress of the materail
MaxYieldCheck = Fails(s_MaxVonMises,YieldStrength);

c = [MaxYieldCheck glob_buck loc_skin_buck];
end
