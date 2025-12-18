function [frame, frameWeights, frameXoptim] = sizeFramesElasticCenter(obj, Loadcases, Thickness)
    Sections = obj.Sections;
    pres = obj.Loads.DifferentialPressure.Cruise;
    
    fprintf('Performing frames sizing routine, this may take several minutes...\n')

    %% Reassign names
    x0 = Sections.x0';

    r1 = Sections.r1';
    r2 = Sections.r2';
    r3 = Sections.r3';

    a1 = Sections.a1';
    a2 = Sections.a2';
    a3 = Sections.a3';

    r1z = Sections.r1zcenter';
    r2z = Sections.r2zcenter';
    r3z = Sections.r3zcenter';

    r1x = Sections.r1ycenter';
    r2x = Sections.r2ycenter';
    r3x = Sections.r3ycenter';

    %% Make center sections, assuming straight panels in between
%     xCenterSections = obj.AvgValues(Sections.x0)';

    r1CenterSections = obj.AvgValues(r1);
%     r2CenterSections = obj.AvgValues(r2);
%     r3CenterSections = obj.AvgValues(r3);
% 
%     a1CenterSections = obj.AvgValues(Sections.a1)';
%     a2CenterSections = obj.AvgValues(Sections.a2)';
%     a3CenterSections = obj.AvgValues(Sections.a3)';
%     awallCenterSections = obj.AvgValues(Sections.beta)';
% 
%     h2CenterSections = obj.AvgValues(Sections.h2)';

    % Sections.w is the half-width
%     w1CenterSections = obj.AvgValues(Sections.w)';
%     w2CenterSections = obj.AvgValues(Sections.w2)';
% 
%     r1zCenterSections = obj.AvgValues(Sections.r1zcenter)';
%     r2zCenterSections = obj.AvgValues(Sections.r2zcenter)';
%     r3zCenterSections = obj.AvgValues(Sections.r3zcenter)';
% 
%     r1xCenterSections = obj.AvgValues(Sections.r1ycenter)';
%     r2xCenterSections = obj.AvgValues(Sections.r2ycenter)';
%     r3xCenterSections = obj.AvgValues(Sections.r3ycenter)';

    NBoomsArc2  = 11;
    NBoomsArc1HalfSection = 10;
    NBoomsArc3HalfSection = 10;
    NBoomsHalfSection = NBoomsArc1HalfSection + NBoomsArc2 + NBoomsArc3HalfSection;

%     A1Spacing = a1CenterSections./(NBoomsArc1HalfSection); % actual stringer spacing along arc 1
%     A2Spacing = a2CenterSections./(NBoomsArc2-1); % actual stringer spacing along arc 2
%     A3Spacing = a3CenterSections./(NBoomsArc3HalfSection); % actual stringer spacing along arc 3
    
    A1SpacingSec = a1./(NBoomsArc1HalfSection); % actual stringer spacing along arc 1
    A2SpacingSec = a2./(NBoomsArc2-1); % actual stringer spacing along arc 2
    A3SpacingSec = a3./(NBoomsArc3HalfSection); % actual stringer spacing along arc 3

    NumCenterSections = numel(r1CenterSections);
    
    %% Frame lengths
    framedS = [A1SpacingSec.*r1 A2SpacingSec.*r2 A3SpacingSec.*r3];
    L = repmat(diff(x0),1,3);
    frameA = framedS(1:end-1,:).*0.5.*L+framedS(2:end,:).*0.5.*L; % per section
    framePressureForceMatrix = frameA*pres; % per section

    %% PARFOR Initialization
    frameForceQMatrix = zeros(length(x0),NBoomsHalfSection-1);
    frameForceFMatrix = zeros(length(x0),NBoomsHalfSection-1);
    frameMomentMatrix = zeros(length(x0),NBoomsHalfSection-1);
    frameForceVMatrix = zeros(length(x0),NBoomsHalfSection-1);
    frameForceHMatrix = zeros(length(x0),NBoomsHalfSection-1);
    
    frameNormalMatrix = zeros(length(x0),NBoomsHalfSection-1);
    frameShearMatrix = zeros(length(x0),NBoomsHalfSection-1);
    ShearflowMatrix = zeros(length(x0),NBoomsHalfSection-1);
    
    frameDXMatrix = zeros(length(x0),NBoomsHalfSection-1);
    frameDYMatrix = zeros(length(x0),NBoomsHalfSection-1);
    
    frameXMatrix = zeros(length(x0),NBoomsHalfSection-1);
    frameYMatrix = zeros(length(x0),NBoomsHalfSection-1);
    
%     figure
%     hold on
%% Perform Calculations
    for i = 1:NumCenterSections

        A1SpacingPrevSec = A1SpacingSec(i); % actual stringer spacing along arc 1
        A2SpacingPrevSec = A2SpacingSec(i); % actual stringer spacing along arc 2
        A3SpacingPrevSec = A3SpacingSec(i); % actual stringer spacing along arc 3
        % Compute Y-position of booms in half cross-section
        BoomYMatrixPrevSec = zeros(1, NBoomsHalfSection);
        % Compute X-position of booms in half cross-section
        BoomXMatrixPrevSec = zeros(1, NBoomsHalfSection);

        [boomNo, spacing] = meshgrid(NBoomsArc1HalfSection:-1:1, A1SpacingPrevSec);
        boomArcPos = boomNo.*spacing;
        BoomYMatrixPrevSec(:, 1:NBoomsArc1HalfSection) = cos(repmat(a1(i), 1, NBoomsArc1HalfSection) - boomArcPos).*repmat(r1(i), 1, NBoomsArc1HalfSection) + repmat(r1z(i), 1, NBoomsArc1HalfSection);
        BoomXMatrixPrevSec(:, 1:NBoomsArc1HalfSection) = sin(repmat(a1(i), 1, NBoomsArc1HalfSection) - boomArcPos).*repmat(r1(i), 1, NBoomsArc1HalfSection) + repmat(r1x(i), 1, NBoomsArc1HalfSection);
        [boomNo, spacing] = meshgrid(0:NBoomsArc2-1, A2SpacingPrevSec);
        boomArcPos = boomNo.*spacing;
        BoomYMatrixPrevSec(:, NBoomsArc1HalfSection+1:NBoomsArc1HalfSection+NBoomsArc2) = cos(repmat(a1(i), 1, NBoomsArc2) + boomArcPos).*repmat(r2(i), 1, NBoomsArc2) + repmat(r2z(i), 1, NBoomsArc2);
        BoomXMatrixPrevSec(:, NBoomsArc1HalfSection+1:NBoomsArc1HalfSection+NBoomsArc2) = sin(repmat(a1(i), 1, NBoomsArc2) + boomArcPos).*repmat(r2(i), 1, NBoomsArc2) + repmat(r2x(i), 1, NBoomsArc2);
        [boomNo, spacing] = meshgrid(1:NBoomsArc3HalfSection, A3SpacingPrevSec);
        boomArcPos = boomNo.*spacing;
        BoomYMatrixPrevSec(:, NBoomsArc1HalfSection+1+NBoomsArc2:end) = cos(repmat(a1(i)+a2(i), 1, NBoomsArc3HalfSection) + boomArcPos).*repmat(r3(i), 1, NBoomsArc3HalfSection) + repmat(r3z(i), 1, NBoomsArc3HalfSection);
        BoomXMatrixPrevSec(:, NBoomsArc1HalfSection+1+NBoomsArc2:end) = sin(repmat(a1(i)+a2(i), 1, NBoomsArc3HalfSection) + boomArcPos).*repmat(r3(i), 1, NBoomsArc3HalfSection) + repmat(r3x(i), 1, NBoomsArc3HalfSection);

        %%% FOLLOWING ARE ONLY USED FOR PLOTTING!!!
        % Compute Y-position of booms in half cross-section
        BoomYMatrixNextSec = zeros(1, NBoomsHalfSection);
        % Compute X-position of booms in half cross-section
        BoomXMatrixNextSec = zeros(1, NBoomsHalfSection);
        
        A1SpacingNextSec = A1SpacingSec(i+1); % actual stringer spacing along arc 1
        A2SpacingNextSec = A2SpacingSec(i+1); % actual stringer spacing along arc 2
        A3SpacingNextSec = A3SpacingSec(i+1); % actual stringer spacing along arc 3

        [boomNo, spacing] = meshgrid(NBoomsArc1HalfSection:-1:1, A1SpacingNextSec);
        boomArcPos = boomNo.*spacing;
        BoomYMatrixNextSec(:, 1:NBoomsArc1HalfSection) = cos(repmat(a1(i+1), 1, NBoomsArc1HalfSection) - boomArcPos).*repmat(r1(i+1), 1, NBoomsArc1HalfSection) + repmat(r1z(i+1), 1, NBoomsArc1HalfSection);
        BoomXMatrixNextSec(:, 1:NBoomsArc1HalfSection) = sin(repmat(a1(i+1), 1, NBoomsArc1HalfSection) - boomArcPos).*repmat(r1(i+1), 1, NBoomsArc1HalfSection) + repmat(r1x(i+1), 1, NBoomsArc1HalfSection);
        [boomNo, spacing] = meshgrid(0:NBoomsArc2-1, A2SpacingNextSec);
        boomArcPos = boomNo.*spacing;
        BoomYMatrixNextSec(:, NBoomsArc1HalfSection+1:NBoomsArc1HalfSection+NBoomsArc2) = cos(repmat(a1(i+1), 1, NBoomsArc2) + boomArcPos).*repmat(r2(i+1), 1, NBoomsArc2) + repmat(r2z(i+1), 1, NBoomsArc2);
        BoomXMatrixNextSec(:, NBoomsArc1HalfSection+1:NBoomsArc1HalfSection+NBoomsArc2) = sin(repmat(a1(i+1), 1, NBoomsArc2) + boomArcPos).*repmat(r2(i+1), 1, NBoomsArc2) + repmat(r2x(i+1), 1, NBoomsArc2);
        [boomNo, spacing] = meshgrid(1:NBoomsArc3HalfSection, A3SpacingNextSec);
        boomArcPos = boomNo.*spacing;
        BoomYMatrixNextSec(:, NBoomsArc1HalfSection+1+NBoomsArc2:end) = cos(repmat(a1(i+1)+a2(i+1), 1, NBoomsArc3HalfSection) + boomArcPos).*repmat(r3(i+1), 1, NBoomsArc3HalfSection) + repmat(r3z(i+1), 1, NBoomsArc3HalfSection);
        BoomXMatrixNextSec(:, NBoomsArc1HalfSection+1+NBoomsArc2:end) = sin(repmat(a1(i+1)+a2(i+1), 1, NBoomsArc3HalfSection) + boomArcPos).*repmat(r3(i+1), 1, NBoomsArc3HalfSection) + repmat(r3x(i+1), 1, NBoomsArc3HalfSection);
        %%% END PLOTTING MATRIX

        dxPrev = diff(BoomXMatrixPrevSec);
        dyPrev = diff(BoomYMatrixPrevSec);
        
        dxNext = diff(BoomXMatrixNextSec);
        dyNext = diff(BoomYMatrixNextSec);
        
        thetaPrev = atan(dxPrev./(-dyPrev));
        thetaNext = atan(dxNext./(-dyNext));
        
        frameForceMatrix = [repmat(framePressureForceMatrix(i,1),1,NBoomsArc1HalfSection) ...
            repmat(framePressureForceMatrix(i,2),1,NBoomsArc2-1) ...
            repmat(framePressureForceMatrix(i,3),1,NBoomsArc3HalfSection)];
        
        frameForceQMatrix(i,:) = frameForceQMatrix(i,:) + (frameForceMatrix/2).*cos(thetaPrev);
        frameForceQMatrix(i+1,:) = frameForceQMatrix(i+1,:) + (frameForceMatrix/2).*cos(thetaNext);
        
        frameForceFMatrix(i,:) = frameForceFMatrix(i,:) + (frameForceMatrix/2).*sin(thetaPrev);
        frameForceFMatrix(i+1,:) = frameForceFMatrix(i+1,:) + (frameForceMatrix/2).*sin(thetaNext);
        
        frameDXMatrix(i,:) = dxPrev;
        frameDYMatrix(i,:) = dyPrev;
        
        frameXMatrix(i,:) = obj.AvgValues(BoomXMatrixPrevSec);
        frameYMatrix(i,:) = obj.AvgValues(BoomYMatrixPrevSec);
        
        if i == NumCenterSections
            frameXMatrix(i+1,:) = obj.AvgValues(BoomXMatrixNextSec);
            frameYMatrix(i+1,:) = obj.AvgValues(BoomYMatrixNextSec);
            
            frameDXMatrix(i+1,:) = dxNext;
            frameDYMatrix(i+1,:) = dyNext;
        end
        
        %% Sheafflow
        repFramedS = [repmat(framedS(i,1),1,NBoomsArc1HalfSection) ...
            repmat(framedS(i,2),1,NBoomsArc2-1) ...
            repmat(framedS(i,3),1,NBoomsArc3HalfSection)];
        plotShear = Thickness.PlotShear{i};
        repShear = plotShear{1}(:,1)';
        repShear = repShear*1.5;
        plotBooms = Thickness.PlotBooms{i};
        ymat = plotBooms{2};
        zmat = plotBooms{3};
        plotdS = sqrt(diff(ymat(:,1)).^2+diff(zmat(:,1)).^2);
        plotdS = [0; plotdS];
        totS = zeros(size(plotdS));
        totframeS = zeros(size(repFramedS));
        for j = 2:length(plotdS)
            totS(j) = totS(j-1) + plotdS(j);
        end
        for j = 2:length(totframeS)
            totframeS(j) = totframeS(j-1) + repFramedS(j);
        end

        interpShear = interp1(obj.AvgValues(totS), repShear', totframeS,'linear','extrap');
        
        ShearflowMatrix(i,:) = interpShear;
    end
    
    %% Compute Internal Forces and Moments for frame as cantilever beam
    Sy = obj.Loadcases.Total.Shear;
       
    AllCaseShearMax = {Loadcases.Arc1.Shear.MaxShearflow,...
                   Loadcases.Arc2.Shear.MaxShearflow,...
                   Loadcases.Arc3.Shear.MaxShearflow};
    for i = 1:length(x0)
%         shearflow = zeros(1,3);
%         for k = 1:3 % for arc 1, 2 and 3
%             CaseShearMax= AllCaseShearMax{k};
%             [~, imax] = max(abs(CaseShearMax(i,:)));
%             shearflow(k) = CaseShearMax(i,imax);
%         end

%         repShear = [repmat(shearflow(1,1),1,NBoomsArc1HalfSection) ...
%             repmat(shearflow(1,2),1,NBoomsArc2-1) ...
%             repmat(shearflow(1,3),1,NBoomsArc3HalfSection)];

        repFramedS = [repmat(framedS(i,1),1,NBoomsArc1HalfSection) ...
            repmat(framedS(i,2),1,NBoomsArc2-1) ...
            repmat(framedS(i,3),1,NBoomsArc3HalfSection)];

        if i == 1 || i == length(x0)
            interpShear = zeros(size(repFramedS));
        else
            interpShear = ShearflowMatrix(i,:) - ShearflowMatrix(i-1,:);
        end
        
        dx = frameDXMatrix(i,:);
        dy = frameDYMatrix(i,:);
        theta = atan(dx./(-dy));
        
        % Plot without shear force
%         plot3(repmat(x0(i), NBoomsHalfSection-1,1), frameXMatrix(i,:), frameYMatrix(i,:), 'k')
%         quiver3(repmat(x0(i), 1, NBoomsHalfSection-1), frameXMatrix(i,:), frameYMatrix(i,:),...
%             zeros(1,NBoomsHalfSection-1), frameForceQMatrix(i,:), zeros(1,NBoomsHalfSection-1), 'r');
%         quiver3(repmat(x0(i), 1, NBoomsHalfSection-1), frameXMatrix(i,:), frameYMatrix(i,:),...
%             zeros(1,NBoomsHalfSection-1), zeros(1,NBoomsHalfSection-1), frameForceFMatrix(i,:), 'b');

        shearforce = interpShear.*repFramedS;
%         shearforce = 0;
        
%         frameForceQMatrix(i,:) = frameForceQMatrix(i,:) + shearforce.*sin(theta);
%         frameForceFMatrix(i,:) = frameForceFMatrix(i,:) - shearforce.*cos(theta);
        frameForceQMatrix(i,:) = shearforce.*sin(theta);
        frameForceFMatrix(i,:) = - shearforce.*cos(theta);
        if i == length(x0)-1
%             frameForceQMatrix(i+1,:) = frameForceQMatrix(i+1,:) + shearforce.*sin(theta);
%             frameForceFMatrix(i+1,:) = frameForceFMatrix(i+1,:) - shearforce.*cos(theta);
            frameForceQMatrix(i+1,:) = shearforce.*sin(theta);
            frameForceFMatrix(i+1,:) = - shearforce.*cos(theta);
        end
        
%         quiver3(repmat(x0(i), 1, NBoomsHalfSection-1), frameXMatrix(i,:), frameYMatrix(i,:),...
%             zeros(1,NBoomsHalfSection-1), frameForceQMatrix(i,:), zeros(1,NBoomsHalfSection-1), 'g');
%         quiver3(repmat(x0(i), 1, NBoomsHalfSection-1), frameXMatrix(i,:), frameYMatrix(i,:),...
%             zeros(1,NBoomsHalfSection-1), zeros(1,NBoomsHalfSection-1), frameForceFMatrix(i,:), 'g');

    end
%     axis equal
    for i = 1:length(x0)
        V1 = 0;
        H1 = 0;
        M1 = 0;
        dx = frameDXMatrix(i,:);
        dy = frameDYMatrix(i,:);
        theta = atan(dx./(-dy));
        alpha = pi - (-theta);
        for j = 1:NBoomsHalfSection-1
            M1 = M1 + V1*frameDXMatrix(i,j) - H1*frameDYMatrix(i,j) + ...
                frameForceFMatrix(i,j)*0.5*frameDXMatrix(i,j) -  ...
                frameForceQMatrix(i,j)*0.5*frameDYMatrix(i,j);
            V1 = V1 + frameForceFMatrix(i,j);
            H1 = H1 + frameForceQMatrix(i,j);
            frameForceVMatrix(i,j) = V1;
            frameForceHMatrix(i,j) = H1;
            frameMomentMatrix(i,j) = M1;
            frameNormalMatrix(i,j) = H1*cos(alpha(j)) + V1*sin(alpha(j));
            frameShearMatrix(i,j) = V1*cos(alpha(j)) - H1*sin(alpha(j));
        end
    end
    
%     I = ones(length(x0),NBoomsHalfSection-1);
    E = obj.FrameMaterial.YoungModulus;
    matName = obj.FrameMaterial.Name;
    % If its composite!! otherwise different factor
    if strcmp(matName,'Carbon-fiber-reinforced polymer')
        strength = obj.FrameMaterial.TensileYieldStrength*0.8*0.65*0.8;
    else
        [YieldStrength,strength] = obj.FrameMaterial.getStrength(obj.Aircraft.Requirements.NumberOfFlights);
    end
       
    %% Shanley analysis
    Sections = obj.Sections;

    % Obtain moment from the load cases

    Moment = max(obj.Loadcases.Total.Moment,[],2);
    LargestRadius = max([Sections.r1',Sections.r3'],[],2);
    FuselageHeight = Sections.h1'+Sections.h2'+Sections.h3';
    FrameSpacing = obj.ModuleInput.FuselageFrameSpacing;

    Cf = 1/16000; % Shanley constant

    c1 = Cf*(2*LargestRadius).^2.*Moment;
    c2 = FrameSpacing;
    EIreq = c1./c2;
    Ireq = EIreq./E;

    %% Per frame optimization
    % Assume I-shape cross-section
    % All members equal thickness t
    % Web has height (h-t)
    % Flanges have width b
    % Minimize weight
    
    frameWeights = zeros(length(x0),1);
    
    FuselageResults = obj.Results;
    if isfield(FuselageResults, 'Frames') % Results not empty
        % Add check to see if results have correct size for current geometry
        % (num sections, num panels per section etc.)
        frameXoptim = FuselageResults.Frames.xOptim;
    else
        frameXoptim = 0;%ones(length(x0),(NBoomsHalfSection-1)*4)*0.02;
    end
    if size(frameXoptim,1) ~= length(x0)
        frameXoptim = ones(length(x0),(NBoomsHalfSection-1)*4)*0.02;
    else
        fprintf('Using previous frame results...\n')
    end
    
    N = (NBoomsHalfSection-1);
    
    lb = zeros(N*4,1)+0.0012;
    ub = ones(N*4,1)*0.2;
%     lb(1:N) = 0.005; % h
%     lb(N+1:2*N) = 0.005; % b
%     ub(N+1:2*N) = 0.4; % b
%     ub(2*N+1:end) = 0.1; % t and t2
    
%% Linear Equality and Inequality Constraints
% The equality constraints make the cross-sections of the frames identical
% for each arc in each separate frame. This means the different arcs can
% have different cross-sections. By removing these constraints, a
% completely varying cross-section may be obtained, but the optimizer does
% not seem to handle this well. Moreover, this is much faster.
% The inequality constraints make sure that b > t2, such that the I shape
% is maintained (otherwise the web is thicker than the flanges are wide)

    Beq = zeros(N*4-4-2*4,1);
    A =  zeros(N,N*4);
    for i=1:N
        for j=1:N*4
            if j >= N+1 && j <= 2*N % b
                A(i,j) = -1;
            end
            if j >= 3*N+1 % t2
                A(i,j) = 1;
            end
        end
    end
    subA = [zeros(N-1,1) eye(N-1)*-1] + [eye(N-1) zeros(N-1,1)];
    subA2 = zeros(N-1,N);

    row1 = [subA subA2 subA2 subA2];
    row1([NBoomsArc1HalfSection NBoomsArc1HalfSection+NBoomsArc2-1],:) = [];
    
    row2 = [subA2 subA subA2 subA2];
    row2([NBoomsArc1HalfSection NBoomsArc1HalfSection+NBoomsArc2-1],:) = [];

    row3 = [subA2 subA2 subA subA2];
    row3([NBoomsArc1HalfSection NBoomsArc1HalfSection+NBoomsArc2-1],:) = [];

    row4 = [subA2 subA2 subA2 subA];
    row4([NBoomsArc1HalfSection NBoomsArc1HalfSection+NBoomsArc2-1],:) = [];
    
    Aeq = [row1; row2; row3; row4];
    B = zeros(N,1);
    
    %% Perform Optimization
    frameTotalMomentMatrix = zeros(length(x0),NBoomsHalfSection-1);
    
    frameDens = obj.FrameMaterial.Density;
    nu = obj.FrameMaterial.PoissonRatio;

    for i = 1:length(x0)
        x_guess = frameXoptim(i,:)';
        
        repFramedS = [repmat(framedS(i,1),1,NBoomsArc1HalfSection) ...
            repmat(framedS(i,2),1,NBoomsArc2-1) ...
            repmat(framedS(i,3),1,NBoomsArc3HalfSection)];

        objfun = @(x)getFrameWeight(x, repFramedS', frameDens);
        con = @(x)getFrameMaterialFailure(x, repFramedS', frameYMatrix(i,:)', ...
            frameXMatrix(i,:)', obj.FrameMaterial, strength, frameMomentMatrix(i,:)', frameNormalMatrix(i,:)', frameShearMatrix(i,:)', Ireq(i));
        
        fminoptions = optimset('Display','none','Algorithm','sqp',...
            'MaxFunEvals',100000,'MaxIter',5000,...
            'TolX',1e-6,'TolFun',1e-3,'TolCon',1e-3);
        
        [res_x, funval] = fmincon(objfun, x_guess, A,B,Aeq,Beq,lb,ub,con,fminoptions);
        
        frameWeights(i) = funval*2*frameDens;
        frameXoptim(i,:) = res_x';
        
        h = res_x(1:N);
        b = res_x(N+1:2*N);
        t = res_x(2*N+1:3*N);
        t2 = res_x(3*N+1:end);

        I = 1/12*t2.*h.^3 + 2/12*b.*t.^3 + 2*b.*t.*(h/2+t/2).^2;
        
        Ymat = frameYMatrix(i,:)';
        Xmat = frameXMatrix(i,:)';
        Ms = frameMomentMatrix(i,:)';

        w = repFramedS'./I;

        wy = w.*Ymat;
        wy2 = w.*Ymat.^2;
        y_bar = sum(wy)./sum(w);

        newFrameY = Ymat-y_bar;

        Ix2 = sum((newFrameY.^2.*repFramedS')./(E.*I)); % verified that is equal to Ix/E

        Iy = sum((Xmat.^2.*repFramedS')./(E.*I));

        phi_s = Ms.*w./E;

        M0 = -sum(phi_s)./(sum(repFramedS'./(E.*I)));
        X0 = sum(phi_s.*newFrameY)./Ix2;

        M = Ms +  M0 - ...
            X0.*newFrameY;% + ...
        frameTotalMomentMatrix(i,:) = M;
    end
%     figure
%     surf(x0,1:NBoomsHalfSection-1,frameTotalMomentMatrix')
        
%% Extract Smeared Frame Thicknesss
    frame = struct;
    frame.Arc1 = zeros(length(x0)-1,1);
    frame.Arc2 = zeros(length(x0)-1,1);
    frame.Arc3 = zeros(length(x0)-1,1);
    
    for i = 1:length(x0)
        repFramedS = [repmat(framedS(i,1),1,NBoomsArc1HalfSection) ...
            repmat(framedS(i,2),1,NBoomsArc2-1) ...
            repmat(framedS(i,3),1,NBoomsArc3HalfSection)];

        res_x = frameXoptim(i,:);
                
        h = res_x(1:N);
        b = res_x(N+1:2*N);
        t = res_x(2*N+1:3*N);
        t2 = res_x(3*N+1:end);
        
        frameArea = 2*b.*t+h.*t2;

        frameVolume = repFramedS.*frameArea;
        
        if i < length(x0)
            if i == 1
                sectionA = repFramedS.*L(i);
                factor = 1;
            else
                sectionA = repFramedS.*L(i)/2;
                factor = 0.5;
            end
            
            frame.Arc1(i) = frame.Arc1(i) + ...
                sum(frameVolume(1:NBoomsArc1HalfSection)*factor) / ...
                sum(sectionA(1:NBoomsArc1HalfSection));
            frame.Arc2(i) = frame.Arc2(i) + ...
                sum(frameVolume(NBoomsArc1HalfSection+1:NBoomsArc1HalfSection+NBoomsArc2)*factor) / ...
                sum(sectionA(NBoomsArc1HalfSection+1:NBoomsArc1HalfSection+NBoomsArc2));
            frame.Arc3(i) = frame.Arc3(i) + ...
                sum(frameVolume(NBoomsArc1HalfSection+NBoomsArc2+1:end)*factor) / ...
                sum(sectionA(NBoomsArc1HalfSection+NBoomsArc2+1:end));
        end
        if i > 1
            if i == length(x0)
                sectionA = repFramedS.*L(i-1);
                factor = 1;
            else
                sectionA = repFramedS.*L(i-1)/2;
                factor = 0.5;
            end
            
            frame.Arc1(i-1) = frame.Arc1(i-1) + ...
                sum(frameVolume(1:NBoomsArc1HalfSection)*factor) / ...
                sum(sectionA(1:NBoomsArc1HalfSection));
            frame.Arc2(i-1) = frame.Arc2(i-1) + ...
                sum(frameVolume(NBoomsArc1HalfSection+1:NBoomsArc1HalfSection+NBoomsArc2)*factor) / ...
                sum(sectionA(NBoomsArc1HalfSection+1:NBoomsArc1HalfSection+NBoomsArc2));
            frame.Arc3(i-1) = frame.Arc3(i-1) + ...
                sum(frameVolume(NBoomsArc1HalfSection+NBoomsArc2+1:end)*factor) / ...
                sum(sectionA(NBoomsArc1HalfSection+NBoomsArc2+1:end));
        end
    end
end

function [frameWeight] = getFrameWeight(x, framedS, rho)
    % frame has N sections
    % framedS is then a 1xN vector
    % x is column vector of length 3*N, where the first N entries are h, the
    % second N entries b and the last N entries t
    % rho is material density

    N = numel(x)/4;
    h = x(1:N);
    b = x(N+1:2*N);
    t = x(2*N+1:3*N);
    t2 = x(3*N+1:end);

    frameArea = 2*b.*t+h.*t2;

    frameWeight = sum(framedS.*frameArea);
end

function [failure, ceq] = getFrameMaterialFailure(x, framedS, Ymat, Xmat, FrameMaterial, strength, Ms, Normal, S, Ireq)
    ceq = 0;
    N = numel(x)/4;
    h = x(1:N);
    b = x(N+1:2*N);
    t = x(2*N+1:3*N);
    t2 = x(3*N+1:end);
    
    %% Material
    matName = FrameMaterial.Name;
    E = FrameMaterial.YoungModulus;
    nu = FrameMaterial.PoissonRatio;
    
    %% Cross-Section
    
    I = 1/12*t2.*h.^3 + 2/12*b.*t.^3 + 2*b.*t.*(h/2+t/2).^2;
    
    frameArea = 2*b.*t+h.*t2;
    
    w = framedS./I;
    
    wy = w.*Ymat;
    wy2 = w.*Ymat.^2;
    y_bar = sum(wy)./sum(w);
    
    newFrameY = Ymat-y_bar;
    
    Ix = sum(wy2)-sum(w).*y_bar.^2;
    
    Ix2 = sum((newFrameY.^2.*framedS)./(E.*I)); % verified that is equal to Ix/E
    
    Iy = sum((Xmat.^2.*framedS)./(E.*I));
    
    phi_s = Ms.*w./E;
       
    M0 = -sum(phi_s)./(sum(framedS./(E.*I)));
    X0 = sum(phi_s.*newFrameY)./Ix2;
    Y0 = -sum(phi_s.*Xmat)./Iy;
    
    M = Ms +  M0 - ...
        X0.*newFrameY;% + ...
%         Y0.*Xmat; % This row should be zero

% Positive M is compression on lower flange (away from skin)

    fs = S./(h.*t2);
    Stress1 = M.*(h/2+t)./I*1.5 + Normal./frameArea; % safety factor
    Stress2 = 0;
    Stress12 = fs*1.5;
    
    failure2 = Ireq ./ I - 1;
    
    comp_stress_web = M.*(h/2)./I*1.5 + Normal./frameArea;
    comp_stress_web(comp_stress_web < 0) = 0; % < 0 may seem odd, but it is correct:
    % Notice that positive M gives compression in lower flange

    comp_stress_lwfl = M.*(h/2+t)./I*1.5 + Normal./frameArea;
    comp_stress_lwfl(comp_stress_lwfl < 0) = 0;

    comp_stress_upfl = -M.*(h/2+t)./I*1.5 + Normal./frameArea;
    comp_stress_upfl(comp_stress_upfl < 0) = 0;

    
    %% Crippling
    if strcmp(matName,'Carbon-fiber-reinforced polymer')
        fETW = 0.8;  % worst environmental conditions
        fBVID= 0.65; % barely visible impact damage
        fMAT = 0.8;  % material scatter
        XT = 2068e6*fETW*fBVID*fMAT; % Longitudinal tensile strength 
        XC = 1723e6*fETW*fBVID*fMAT;   % Longitudinal compressive strength 
        YT = 96.5e6*fETW*fBVID*fMAT;     % Transverse tensile strength 
        YC = 338e6*fETW*fBVID*fMAT;    % Transverse compressive strength 
        S  = 124e6*fETW*fBVID*fMAT;    % Shear strength
        %% Tsai-Wu Failure
        TWcr = Stress1.^2./(XT*XC) + ...
            Stress2.^2./(YT*YC) - ...
            sqrt(1/XT/XC/YT/YC).*...
            Stress1.*Stress2 + ...
            (1/XT - 1/XC).*Stress1 + ...
            (1/YT - 1/YC).*Stress2 + ...
            Stress12.^2./S^2;
        
        failure1 = TWcr - 1;
        %% OEF
        ratio_web = zeros(N,1);
        ratio_upfl = zeros(N,1);
        ratio_lwfl = zeros(N,1);
        for i = 1:N
            if b(i)/2 >= 2.91*t(i)
                ratio_lwfl(i) = 2.151/(((b(i)/2)/t(i))^0.717); % (C8.5.1 eq8.42)
            else
                ratio_lwfl(i) = 1;
            end
            %% NEF
            if h(i) >= 11.07*t2(i)
                ratio_web(i) = 14.92/((h(i)/t2(i))^1.124); % (C8.5.2 eq8.47)
            else
                ratio_web(i) = 1;
            end
            if b(i)/2 >= 11.07*t(i)
                ratio_upfl(i) = 14.92/(((b(i)/2)/t(i))^1.124); % (C8.5.2 eq8.47)
            else
                ratio_upfl(i) = 1;
            end
        end
        %%
        failure3 = comp_stress_web ./ (ratio_web * XC) - 1;
        failure4 = comp_stress_upfl ./ (ratio_upfl * XC) - 1;
        failure5 = comp_stress_lwfl ./ (ratio_lwfl * XC) - 1;
    else % Metal
        %% Von Misses Yield
        UltStress = sqrt(Stress1.^2 - Stress1.*Stress2 + Stress2.^2 + 3*Stress12.^2);
        failure1 = UltStress ./ strength - 1;

        %% Crippling
        constant1 = pi.^2.*E/(12*(1-nu^2)).*(t./(b/2)).^2;
        constant2 = pi.^2.*E/(12*(1-nu^2)).*(t2./h).^2;

        % Local buckling - One edge clamped, one edge simply supported (web)
        k = 5.42;
        s_nef_clamped_ss =  k.*constant2;
        % Local buckling - Clamped support at both long edges  [naca tn 3781]
        % (top flange)
        k = 6.98;
        s_nef_clamped =  k.*constant1;
        % Local buckling - One edge free other simply supported [naca tn 3781]
        % (lower flange)
        k = 0.43;
        s_oef_ss = k.*constant1;

        failure3 = comp_stress_web ./ s_nef_clamped_ss - 1;
        failure4 = comp_stress_upfl ./ s_nef_clamped - 1;
        failure5 = comp_stress_lwfl ./ s_oef_ss - 1;
    end
    failure = [failure1; failure2; failure3; failure4; failure5];
%     failure = failure1;
    
%     fprintf('Maximum failure: %f \n', max(failure))
    
    if any(isnan(failure)) || any(isinf(failure))
        disp('oops')
    end
end