function [newAF] = BWBairfoilIntersection(obj,PressShell,spanPos)
% This function creates the fuselage airfoils of the BWB aircraft by
% intersecting the oval pressure shell at the airfoil Y stations and extracting
% the resulting curves. If either the LE or TE are structural types these
% curves are used as the airfoil nose and tail respectively. If the LE or TE
% are loose types a nose or tail is added to the central intersected curve to
% form the full airfoil
% Malcom Brown - 11/2016

%% Collect airfoil objets and pressure shell geometry
if nargin < 2
    Fuselage = obj.Aircraft.findPart('Fuselage');
    PressShell = Fuselage.Surface.PressureShell;
    individualAF = false;
elseif nargin == 3
    Fuselage = obj.Aircraft.findPart('Fuselage');
    individualAF = true;
else
    Fuselage = obj;
    individualAF = false;
end

if ~individualAF
    AF = Fuselage.Airfoils;
    
    AFposX = arrayfun(@(x) x.Position(1),AF);
    AFposY = arrayfun(@(x) x.Position(2),AF);
    AFposZ = arrayfun(@(x) x.Position(3),AF);
    AFchord = arrayfun(@(x) x.Chord,AF);
    % geometry of the pressure shell
    [X,Y,Z] = PressShell.getGeometry;
    
    % split pressure shell into upper and lower halves and only right hand side
    [~,id] = max(Y(:,1));
    temp = find(Y(:,1)==Y(1,1));
    id2 = temp(2);
    Xup = X(1:id,:); Yup = Y(1:id,:); Zup = Z(1:id,:);
    Xlo = X(id:id2,:); Ylo = Y(id:id2,:); Zlo = Z(id:id2,:);
    
    % only interpolate airfoils overlapping the pressure shell, also not the center airfoil
    noAFint = 0<AFposY & AFposY<=Fuselage.Diameter/2;
    
    obj.Controller.getFigure(95);
    % plotlist(obj.LEcurve,'k')
    hold on
    % plotlist(obj.TEcurve,'k')
    ax = gca;               % get the current axis
    ax.Clipping = 'off';    % turn clipping off
    axis equal
    
    for i = 1:length(AF)
        if noAFint(i)
            IntAFup = intersectPlaneSurf([0 AFposY(i) 0],[0 1 0],Xup,Yup,Zup);
            IntAFlo = intersectPlaneSurf([0 AFposY(i) 0],[0 1 0],Xlo,Ylo,Zlo);
            plotlist(IntAFup,'b.-')
            plotlist(IntAFlo,'g.-')
            % LE and TE points from respective curves for accurate LE and TE of airfoil
            temp = interp1(Fuselage.LEcurve(:,2),[Fuselage.LEcurve(:,1) Fuselage.LEcurve(:,3)],AFposY(i),'spline');
            LEpt = [temp(1) AFposY(i) temp(2)];
            temp = interp1(Fuselage.TEcurve(:,2),[Fuselage.TEcurve(:,1) Fuselage.TEcurve(:,3)],AFposY(i),'spline');
            TEpt = [temp(1) AFposY(i) temp(2)];
            
            %% Leading edge type
            if strcmpi(Fuselage.LEtype,'Loose')
                % --nose will be added to the structural airfoil from a Bezier curve and input shaping parameters
                
                % --Upper Airfoil--
                % split structural airfoil into forward section from max thickness point, TE-LE order
                [~,id] = max(IntAFup(:,3));
                foreIntAFup = flipud(IntAFup(1:id,:));
                                
                angles = atand((foreIntAFup(:,3)-LEpt(3))./(foreIntAFup(:,1)-LEpt(1)));
                [~,id] = max(angles);
                
                convex = false;
                while convex == false
                    intPt = foreIntAFup(id,:);
                    
                    % gradient and z intercept of the final tangent line - giving tangency condition between nose and airfoil
                    m1 = diff(foreIntAFup(id-1:id,3))./diff(foreIntAFup(id-1:id,1));
                    c1 = intPt(3) - m1*intPt(1);
                    
                    % bezier curve control points
                    xCntPt2 = intPt(1)-AF(i).NoseShapePar(1)*(intPt(1)-LEpt(1));
                    zCntPt2 = m1*xCntPt2 + c1;
                    
                    CntPtFU(1,:) = intPt;
                    CntPtFU(2,:) = [xCntPt2 intPt(2) zCntPt2];
                    CntPtFU(3,:) = [LEpt(1) LEpt(2) LEpt(3)+AF(i).NoseShapePar(2)*(intPt(3)-LEpt(3))];
                    CntPtFU(4,:) = LEpt;
                    
                    % bezier curve fo upper nose airfoil cap
                    t = linspace(0,1,20);
                    bPoints = bernsteinMatrix(length(CntPtFU)-1,t);
                    foreFitAFup = bPoints*CntPtFU;
                    
                    mAFend = diff(foreFitAFup(1:3,3))./diff(foreFitAFup(1:3,1));
                    
                    if mAFend(1)<mAFend(2)
                        convex = true;
                    else
                        id = id-1;
                    end
                end
                
                % merge structural and nose airfoils at intersection point - final airfoil with LE adjustments
                idMerge = find(IntAFup(:,3)==intPt(3));
                finAFup = [flipud(foreFitAFup); IntAFup(idMerge+1:end,:)];
                
                % --Lower Airfoil--
                % same procedure as upper airfoil above
                [~,id] = min(IntAFlo(:,3));
                foreIntAFlo = flipud(IntAFlo(1:id,:));
                                
                angles = atand((foreIntAFlo(:,3)-LEpt(3))./(foreIntAFlo(:,1)-LEpt(1)));
                [~,id] = min(angles);
                
                convex = false;
                while convex == false
                    intPt = foreIntAFlo(id,:);
                    
                    m2 = diff(foreIntAFlo(id-1:id,3))./diff(foreIntAFlo(id-1:id,1));
                    c2 = intPt(3) - m2*intPt(1);
                    
                    xCntPt2 = intPt(1)-AF(i).NoseShapePar(3)*(intPt(1)-LEpt(1));
                    zCntPt2 = m2*xCntPt2 + c2;
                    
                    CntPtFL(1,:) = intPt;
                    CntPtFL(2,:) = [xCntPt2 intPt(2) zCntPt2];
                    CntPtFL(3,:) = [LEpt(1) LEpt(2) LEpt(3)+AF(i).NoseShapePar(4)*(intPt(3)-LEpt(3))];
                    CntPtFL(4,:) = LEpt;
                    
                    t = linspace(0,1,20);
                    bPoints = bernsteinMatrix(length(CntPtFL)-1,t);
                    foreFitAFlo = bPoints*CntPtFL;
                    
                    mAFend = diff(foreFitAFlo(1:3,3))./diff(foreFitAFlo(1:3,1));
                    
                    if mAFend(1)>mAFend(2)
                        convex = true;
                    else
                        id = id-1;
                    end
                end
                
                idMerge = find(IntAFlo(:,3)==intPt(3));
                finAFlo = [flipud(foreFitAFlo); IntAFlo(idMerge+1:end,:)];
                
            elseif strcmpi(Fuselage.LEtype,'Structural')
                % --the structural airfoil will be used as the fore section of the actual airfoil (no fairing)
                % find the first airfoil point after the LE
                id = find(IntAFup(:,1)>LEpt(1),1,'first');
                % merge the actual LE point (accuracy) with the remainder of the structural airfoil
                finAFup = [LEpt; IntAFup(id:end,:)];
                % same for the lower side
                id = find(IntAFlo(:,1)>LEpt(1),1,'first');
                finAFlo = [LEpt; IntAFlo(id:end,:)];
            end
            
            %% Trailing edge type
            if any(strcmpi(Fuselage.TEtype,{'Loose','LooseStraight'}))
                % --a tail cone will be added to the structural airfoil from a Bezier curve and input shaping parameters
                
                % --Upper Airfoil--
                % same basic procedure as for the loose LE type
                [~,id] = max(IntAFup(:,3));
                aftIntAFup = IntAFup;%(id:end,:);
                
                angles = atand((aftIntAFup(:,3)-TEpt(3))./(aftIntAFup(:,1)-TEpt(1)));
                [~,id] = min(angles);
                
                convex = false;
                while convex == false
                    intPt = aftIntAFup(id,:);
                    
                    m1 = diff(aftIntAFup(id-1:id,3))./diff(aftIntAFup(id-1:id,1));
                    c1 = intPt(3) - m1*intPt(1);
                    
                    d2 = norm(TEpt-intPt);
                    
                    xCntPt2 = intPt(1)+AF(i).TailShapePar(1)*(TEpt(1)-intPt(1));
                    zCntPt2 = m1*xCntPt2 + c1;
                    
                    CntPtAU(1,:) = intPt;
                    CntPtAU(2,:) = [xCntPt2 intPt(2) zCntPt2];
                    CntPtAU(3,:) = [TEpt(1)-d2*AF(i).TailShapePar(2)*cos(AF(i).TailShapePar(3)) TEpt(2) TEpt(3)+d2*AF(i).TailShapePar(2)*sin(AF(i).TailShapePar(3))];
                    CntPtAU(4,:) = TEpt;
                    
                    t = linspace(0,1,20);
                    bPoints = bernsteinMatrix(length(CntPtAU)-1,t);
                    aftFitAFup = bPoints*CntPtAU;
                    
                    mAFend = diff(aftFitAFup(1:3,3))./diff(aftFitAFup(1:3,1));
                    
                    if mAFend(1)>mAFend(2)
                        convex = true;
                    else
                        id = id-1;
                    end
                end
                
                idMerge = find(finAFup(:,3)==intPt(3));
                finAFup = [finAFup(1:idMerge-1,:); aftFitAFup];
                
                
                % --Lower airfoil--
                [~,id] = min(IntAFlo(:,3));
                aftIntAFlo = IntAFlo(id:end,:);
                
                angles = atand((aftIntAFlo(:,3)-TEpt(3))./(aftIntAFlo(:,1)-TEpt(1)));
                [~,id] = max(angles);
                
                convex = false;
                while convex == false
                    intPt = aftIntAFlo(id,:);
                    
                    m2 = diff(aftIntAFlo(id-1:id,3))./diff(aftIntAFlo(id-1:id,1));
                    c2 = intPt(3) - m2*intPt(1);
                    
                    d2 = norm(TEpt-intPt);
                    
                    xCntPt2 = intPt(1)+AF(i).TailShapePar(4)*(TEpt(1)-intPt(1));
                    zCntPt2 = m2*xCntPt2 + c2;
                    
                    CntPtAL(1,:) = intPt;
                    CntPtAL(2,:) = [xCntPt2 intPt(2) zCntPt2];
                    CntPtAL(3,:) = [TEpt(1)-d2*AF(i).TailShapePar(5)*cos(AF(i).TailShapePar(6)) TEpt(2) TEpt(3)-d2*AF(i).TailShapePar(5)*sin(AF(i).TailShapePar(6))];
                    CntPtAL(4,:) = TEpt;
                    
                    t = linspace(0,1,20);
                    bPoints = bernsteinMatrix(length(CntPtAL)-1,t);
                    aftFitAFlo = bPoints*CntPtAL;
                    
                    mAFend = diff(aftFitAFlo(1:3,3))./diff(aftFitAFlo(1:3,1));
                    
                    if mAFend(1)<mAFend(2)
                        convex = true;
                    else
                        id = id-1;
                    end
                end
                
                idMerge = find(finAFlo(:,3)==intPt(3));
                finAFlo = [finAFlo(1:idMerge-1,:); aftFitAFlo];
                
            elseif strcmpi(Fuselage.TEtype,'Structural')
                % --the structural airfoil will be used as the aft section of the actual airfoil (no fairing)
                id = find(finAFup(:,1)<TEpt(1),1,'last');
                finAFup = [finAFup(1:id,:); TEpt;];
                id = find(finAFlo(:,1)<TEpt(1),1,'last');
                finAFlo = [finAFlo(1:id,:); LEpt;];
            end
            
            plotlist(finAFup,'r.-')
            plotlist(finAFlo,'c.-')
            
            % final output airfoil
            temp = [flipud(finAFup(:,1)) flipud(finAFup(:,3)); finAFlo(2:end,1) finAFlo(2:end,3)];
            AFnew = [temp(:,1)-AFposX(i) temp(:,2)-AFposZ(i)]./AFchord(i);   % scaled with chord
            
            % write final airfoil points to new airfoil file
            Directory = strcat('Data',filesep,'AirfoilDB');
            file = strcat(Directory,filesep,['UpdatedBWBAirfoil' num2str(i)],'.dat');
            
            fid = fopen(file,'wt');
            fprintf(fid,['UpdatedBWBAirfoil' num2str(i) '\n']);
            for p = 1:length(AFnew)
                fprintf(fid,'%.8f %.8f\n',AFnew(p,1),AFnew(p,2));
            end
            fclose(fid);
            
            % update current airfoil object to read in new airfoil points
            % and perform standard Initiator arifoil scaling and sampling routines
            AF(i).Name = ['UpdatedBWBAirfoil' num2str(i)];
            AF(i).update;
            
        end
    end
elseif individualAF
    [X,Y,Z] = Fuselage.getGeometry;
    % split aero shell into upper and lower halves and only right hand side
    id1 = size(X,1)/4;
    id2 = size(X,1)/2;
    Xlo = X(1:id1,:); Ylo = Y(1:id1,:); Zlo = Z(1:id1,:);
    Xup = X(id1+1:id2,:); Yup = Y(id1+1:id2,:); Zup = Z(id1+1:id2,:);
    
    finAFup = intersectPlaneSurf([0 spanPos 0],[0 1 0],Xup,Yup,Zup);
    finAFlo = intersectPlaneSurf([0 spanPos 0],[0 1 0],Xlo,Ylo,Zlo);
    
    % final output airfoil
    temp = [flipud(finAFup(:,1)) flipud(finAFup(:,3)); finAFlo(:,1) finAFlo(:,3)];
    [~,idLE] = min(temp(:,1));
    xLE = temp(idLE,1); zLE = temp(idLE,2);
    AFchord = max(temp(:,1))-min(temp(:,1));
    AFnew = [temp(:,1)-xLE temp(:,2)-zLE]./AFchord;   % scaled with chord
    
    % write final airfoil points to new airfoil file
    Directory = strcat('Data',filesep,'AirfoilDB');
    file = strcat(Directory,filesep,'BWBFusElevatorAirfoil','.dat');
    
    fid = fopen(file,'wt');
    fprintf(fid,'BWBFusElevatorAirfoil\n');
    for p = 1:length(AFnew)
        fprintf(fid,'%.8f %.8f\n',AFnew(p,1),AFnew(p,2));
    end
    fclose(fid);
    
    newAF = Airfoil(obj.Controller,'BWBFusElevatorAirfoil',[xLE spanPos zLE],[0,0,0]);
    newAF.Chord = AFchord;
    
%     twist = atand(AFnew(1,2)-AFnew(idLE,2));
%     newAF.Twist = twist;

end

end