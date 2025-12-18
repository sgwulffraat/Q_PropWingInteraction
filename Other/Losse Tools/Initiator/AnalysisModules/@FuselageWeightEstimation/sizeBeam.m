function [tf,tc,W,Ef] = sizeBeam(tf, tc, FacingMaterial,CoreMaterial,CaseLong,CaseLat,CaseShearflow,Length,TransverseLoad,Cycles,EffectiveLengthMultiplier, frameSpacing, paneltype, IsFloor)
% Optimize the size of a sandwhich beam using global and local failure criteria

    N = size(CaseLong,1);
        
    W = zeros(size(tf));
    Ef = zeros(size(tf));
    
%     'Weight','tf','tc','Ef','L','W','Nx','Nxy','Ny','p'
    
    matName = FacingMaterial.Name;
    if strcmp(matName,'Carbon-fiber-reinforced polymer')
        sand_warning = 0;
        sand_warning_2 = 0;
        load('Opt_Settings/sandwich_model');
        load('Opt_Settings/beam_model');
        numLC = size(CaseLat,2);
        for i=1:N
            %inputMatrix = zeros(N, 5);
            LComp = CaseLat(i,:);
            LComp(LComp > 0) = 0;
            
            LineloadLong = CaseLong(i,:);
            LineloadLong(LineloadLong < 0) =  0;
            
            if strcmpi(paneltype,'sandwich')
                inputSandwich = [repmat(Length(i), numLC, 1) ...
                    repmat(frameSpacing, numLC, 1) ...
                    abs(LComp'/1000) ...
                    abs(CaseShearflow(i,:)')/1000 ...
                    LineloadLong'/1000 ...
                    repmat(abs(TransverseLoad(i))/1000*1.5, numLC, 1)];
                %CaseShearflow(i,:)'/1000 ...

                ranges = diff(scaling_sandwich);

                inputSandwich2 = inputSandwich - repmat(scaling_sandwich(1,5:end),numLC,1);
                inputSandwich_nondim = inputSandwich2 ./ (repmat(ranges(1,5:end),numLC,1));
                
                if any(inputSandwich_nondim(:) > 1) && sand_warning ~= 1
                    fprintf('Too large input value for sandwich!\n')
                    sand_warning = 1;
                end
                if any(inputSandwich_nondim(:) < 0) && sand_warning_2 ~= 1;
                    fprintf('Too small input value for sandwich!\n')
                    sand_warning_2 = 1;
                end

                % Stringer Neural Networks
                W_pred = sim(netW_sandwich, inputSandwich_nondim')';
                tc_pred = sim(nettc_sandwich, inputSandwich_nondim')';
                tf_pred = sim(nettf_sandwich, inputSandwich_nondim')';
                Ef_pred = sim(netEf_sandwich, inputSandwich_nondim')';

                w_dim = W_pred*ranges(1,1)+scaling_sandwich(1,1);
                tc_dim = tc_pred*ranges(1,2)+scaling_sandwich(1,2);
                tf_dim = tf_pred*ranges(1,3)+scaling_sandwich(1,3);
                Ef_dim = Ef_pred*ranges(1,4)+scaling_sandwich(1,4);

                [maxW, imax] = max(w_dim);
                tf(i) = tf_dim(imax);
                tc(i) = tc_dim(imax);
                W(i) = maxW;
                Ef(i) = Ef_dim(imax);
            elseif strcmpi(paneltype, 'stiffened')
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
                
                a = frameSpacing;
                b = Length(i);

                loads = struct;
                loads.NxComp = LineloadLong;
                loads.NxComp(LineloadLong > 0) = 0;
                loads.NxTens = LineloadLong;
                loads.NxTens(LineloadLong < 0) = 0;

                loads.Nxy = abs(CaseShearflow(i,:));

                loads.Hoop = zeros(size(loads.Nxy));

                loads.p = TransverseLoad(i);

               [ minw, newpitch, smeared_thickness, stiffener_E, skin_E, skin_t ] =...
                   FuselageWeightEstimation.GenerateStiffenedPanel( loads, a, b, networks );
                
                tf(i) = smeared_thickness/2;
                tc(i) = 0;
                W(i) = minw;
                Ef(i) = skin_E;
            else
                error('Invalid panel type!')
            end
            if strcmpi(paneltype, 'stiffened') % || IsFloor
                %% Model support beam               
                a = frameSpacing;
                
                tens_lat = CaseLat(i,:);
                tens_lat(tens_lat < 0) = 0;
                
                inputStringer = [Length(i) ...
                    max(tens_lat)/1000*a ...
                    max(abs(LComp/1000))*a];

                ranges_beam = diff(scaling_beam);

                inputStringer2 = inputStringer - scaling_beam(1,4:end);
                inputStringer_nondim = inputStringer2 ./ ranges_beam(1,4:end);

                if any(inputStringer_nondim(:) > 1)
                    fprintf('Too large input value for beam!\n')
                end
                if any(inputStringer_nondim(:) < 0)
                    fprintf('Too small input value for beam!\n')
                end

                % Stringer Neural Networks
                stiff_w = sim(netW_beam, inputStringer_nondim')';

                w_dim = stiff_w*ranges_beam(1,1)+scaling_beam(1,1);

                % Neural network can return negative result values, which should
                % not be possible (but extrapolation appears to be an issue). Put
                % the values where this happens to 0, since the maximum weight will
                % be used.
                if stiff_w < 0
                    fprintf('May not happen for beam\n')
                    w_dim = 0;
                end
                W(i) = W(i) + w_dim;
            end
        end
    else
        lb(1) = 1e-3;
        lb(2) = 1e-9;
        ub(1) = 50e-2;
        ub(2) = 50e-2;

        % Material properties
        Material.CoreDensity        = CoreMaterial.Density;         % Core density
        Material.FacingDensity      = FacingMaterial.Density;         % Facesheet density
        Material.EFacing            = FacingMaterial.YoungModulus;    % Facesheet stiffness
        Material.ECore              = CoreMaterial.YoungModulus;    % Core stiffness
        Material.GCore              = CoreMaterial.ShearModulus;    % Core shear stiffness
        Material.CellSize           = CoreMaterial.CellSize;        % Core cell size
        Material.nuXY               = FacingMaterial.PoissonRatio;    % Poisson ratio in the xy direction
        Material.nuYX               = FacingMaterial.PoissonRatio;    % Poisson ratio in the yx direction

        Material.FacingYieldStrength= FacingMaterial.getStrength(Cycles); % Facesheet yield strength

        fminoptions = optimset('Display', 'none','Algorithm','sqp','MaxFunEvals',1000,'TolX',1e-6,'TolFun',1e-4,'TolCon',1e-4) ;

        for i = 1:N
            % Applied load
            LineloadLat = CaseLat(i,:);
            LineloadLong= CaseLong(i,:);
            Shearflow = CaseShearflow(i,:);
            L = Length(i);
            q = TransverseLoad(i);

            LLComp = LineloadLat;
            LLComp(LLComp>0) = 0;

            LLTens = LineloadLat;
            LLTens(LLTens<0) = 0;

            x0 = zeros(1,2);
            x0(1) = tf(i);
            x0(2) = tc(i);

            objfun = @(x)MassPerArea(x(1), x(2), Material, x0);

            % Anonymous nonlincon function
            confun = @(x)FailureCheck(x(1),x(2),EffectiveLengthMultiplier*L,LLComp*1.5,LLTens*1.5,LineloadLong*1.5,Shearflow*1.5,q*1.5,Material,x0);

            try
                optim_x = fmincon(objfun,ones(size(x0)),[],[],[],[],lb./x0,ub./x0,confun,fminoptions);
            catch e
    %             fprintf('SizeBeam Optim failed! \n x0(1)-Facings=%f \n x0(2)-Core=%f \n', x0(1), x0(2));
    %             [Failure, ~] = FailureCheck(1, 1,EffectiveLengthMultiplier*L,LLComp,LLTens,LineloadLong,Shearflow,q,Material,x0);
    %             disp(Failure);
    %             if exist('optim_x', 'var')
    %                 disp(optim_x);
    %             end
                rethrow(e);
            end

            tf(i) = optim_x(1)*x0(1);
            tc(i) = optim_x(2)*x0(2);
        end
    end
end

function Mass = MassPerArea(tf,tc,Material,x0)
    tf = tf*x0(1);
    tc = tc*x0(2);
    FacingDensity = Material.FacingDensity;
    CoreDensity = Material.CoreDensity;
    Mass  = (CoreDensity*tc+2*tf*FacingDensity);
end

function YieldStress = vonMises(Stress1,Stress2,Stress12)
% Plane stress vos Mises yield criterion
YieldStress = sqrt(Stress1.^2 - Stress1.*Stress2 + Stress2.^2 + 3*Stress12.^2);
end

function [Failure, ceq] = FailureCheck(tf,tc,Length,Pc,Pt,Long,Shearflow,w,m, x0)
ceq = 0;
e = 0;

tf = tf*x0(1);
tc = tc*x0(2);
% Beam section properties
Inertia = 2*tf.*(tc/2+0.5*tf).^2; % moment of inertia of the beam
Ymax  = tc/2+tf; % half of the height of the beam
Area = 2*tf;
EI = m.EFacing.*Inertia;

% % % Transverse load, compressive load
Lambda = sqrt(-Pc/EI);
A = e - w./Lambda.^4/EI;
B = A.* tan(Lambda*Length/2);

% Compressive deflection
v = @(x) A.*cos(Lambda*x) + B.*sin(Lambda*x) - A + w*Length*x./(2*Lambda.^2*EI) - w*x^2./(2*Lambda.^2*EI);

% Moment
M = @(x) -w*Length*x/2 + w*x^2/2 + (-Pc).*(e - v(x));
Mmid = M(Length/2);
M0   = M(0);

% Stress
StressCompW(1,:) = (Pc<0).*(Pc/Area + M0.* Ymax/Inertia);
StressCompW(2,:) = (Pc<0).*(Pc/Area + M0.*-Ymax/Inertia);
StressCompW(3,:) = (Pc<0).*(Pc/Area + Mmid.* Ymax/Inertia);
StressCompW(4,:) = (Pc<0).*(Pc/Area + Mmid.*-Ymax/Inertia);
StressCompW(isnan(StressCompW))=0; % When Pc is zero it will return NaN

% % % Transverse load, tensile load

% Deflection
v = @(x) w*x / 24/ EI * (Length^3 - 2*Length*x^2 + x^3);

% Moment
M = @(x) Pt *(e-v(x)) + w*Length*x/2 - w*x^2/2;

% Stress
StressTensW(1,:) = (Pt./(Area) + M(0)       .*-Ymax./Inertia); % Top of the beam
StressTensW(2,:) = (Pt./(Area) + M(0)       .* Ymax./Inertia); % Bottom of the beam
StressTensW(3,:) = (Pt./(Area) + M(Length/2).*-Ymax./Inertia); % Top of the beam
StressTensW(4,:) = (Pt./(Area) + M(Length/2).* Ymax./Inertia); % Bottom of the beam

% % % Transverse load, no axial load

% Moment
Mmax = w*Length^2/8;

% Stress
Stress0W(1,:) = (Pt==Pc).* ( Mmax  .*-Ymax./Inertia); % Top of the beam
Stress0W(2,:) = (Pt==Pc).* ( Mmax  .* Ymax./Inertia); % Bottom of the beam

% % % No transverse load, compressive and tensile load

% Moment
Mmax = Pc*e;

% Stress
StressComp0(1,:) = Pc/Area + Mmax  .* Ymax./Inertia; % Top of the beam
StressComp0(2,:) = Pc/Area + Mmax  .*-Ymax./Inertia; % Bottom of the beam

% Moment
Mmax = Pt*e;

% Stress
StressTens0(1,:) = Pt/Area + Mmax  .* Ymax./Inertia; % Top of the beam
StressTens0(2,:) = Pt/Area + Mmax  .*-Ymax./Inertia; % Bottom of the beam

% % % Buckling

% Check buckling load for thin sandwich from Allen, "Analysis and design of structural sandwich panels"
Ps  = m.GCore*(tc+tf).^2./tc;
PE2 = m.EFacing*pi^2./Length.^2.*(tf.^3/6+tf.*(tc+tf).^2/2);
PEf = m.EFacing*pi^2./Length.^2.*tf.^3/6;
Pglobal_thick = PE2.*( (1+PEf./Ps-PEf./Ps.*PEf./PE2)./(1+PE2./Ps-PEf./Ps) );

% Pglobal_thin = (1./(1./Peuler+1./Ps)); % Not used
% Peuler = 1/eta * m.EFacing*Inertia.* pi^2./(Length.^2); % Not used Euler buckling

if tc>0 % beam has a core
    % Dimpling failure from NASA/CR-1999-208994
    Pdimpling  = 2*m.EFacing.*tf.^3/(1-m.nuXY*m.nuYX)*1/m.CellSize^2;
    
    % Crimping failure from NASA/CR-1999-208994
    Pcrimping  = tc*m.GCore;
    
    % Facesheet wrinkling from NASA/CR-1999-208994
    Pwrinkling = 0.79*(m.EFacing*m.ECore*m.GCore)^(1/3);
else % beam has no core
    Pwrinkling = inf;
    Pcrimping = inf;
    Pdimpling = inf;
end

PBuckling = min(min(min(Pglobal_thick,Pdimpling),Pcrimping),Pwrinkling);

% Von mises of transverse load, compressive loads
a = vonMises(max(StressCompW),Long./Area,Shearflow./Area);
b = vonMises(min(StressCompW),Long./Area,Shearflow./Area);
VMStressCompW = max(a,b);

% Von mises of transverse load, tensile loads
a = vonMises(max(StressTensW),Long./Area,Shearflow./Area);
b = vonMises(min(StressTensW),Long./Area,Shearflow./Area);
VMStressTensW = max(max(a,b));

% Von mises of transverse load, no axial loads
a = vonMises(max(Stress0W),Long./Area,Shearflow./Area);
b = vonMises(min(Stress0W),Long./Area,Shearflow./Area);
VMStress0W = max(max(a,b));

% Von mises of no transverse load, compressive loads
a = vonMises(max(StressComp0),Long./Area,Shearflow./Area);
b = vonMises(min(StressComp0),Long./Area,Shearflow./Area);
VMStressComp0 = max(max(a,b));

% Von mises of no transverse load, tensile loads
a = vonMises(max(StressTens0),Long./Area,Shearflow./Area);
b = vonMises(min(StressTens0),Long./Area,Shearflow./Area);
VMStressTens0 = max(max(a,b));

if isnan(VMStressTensW) || isnan(VMStress0W) || isnan(VMStressComp0) || isnan(VMStressTens0)
    tf,tc,Length,Pc,Pt,Long,Shearflow,w,m, x0
end

Failure = [Fails(max(-Pc),PBuckling)...
    Fails(VMStressTensW,m.FacingYieldStrength)...
    Fails(VMStress0W,   m.FacingYieldStrength)...
    Fails(VMStressComp0,m.FacingYieldStrength)...
    Fails(VMStressTens0,m.FacingYieldStrength)];
%    Fails(VMStressCompW,m.FacingYieldStrength)...
%    

end

function c = Fails(a,b)
c = (a-b)/b;
end