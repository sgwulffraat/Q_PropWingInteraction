function h = plotLineGeometry(obj,newFigure,topViewHandle,sideViewHandle,frontViewHandle)
%PLOTGEOMETRY Plots the aircraft geometry to a MATLAB figure
% partNames: Cellarray of parts to plot, 'all' plots all parts
% outer: only plot outer geometry
% alpha: face transparency
% newFilge: create new figure

%%


lineColor = 'k';
auxColor = 'g';

defaultColour = ones(1,3)*0.9;

AllParts = obj.Aircraft.findPart('AllParts');
remove = [];
for i = 1:length(AllParts)
    if isa(AllParts{i},'BoxWing')
        [~,~,~,SubParts] = AllParts{i}.getGeometry;
        AllParts = [AllParts SubParts];
        remove = [remove i];
    end
end

AllParts(remove) = [];

if nargin < 2
    newFigure = true;
end

if newFigure
    h = figure;
    h.Name = 'Top view';
    top = gca;
    axis equal
    hold on
    view(0,90)
    h = figure;
    h.Name = 'Side view';
    side = gca;
    axis equal
    hold on
    view(0,0)
    h = figure;
    h.Name = 'Front view';
    front = gca;
    axis equal
    hold on
    view(-90,0)
else
    figure(topViewHandle)
    top = gca;
    axis equal
    hold on
    view(0,90)
    figure(sideViewHandle)
    side = gca;
    axis equal
    hold on
    view(0,0)
    figure(frontViewHandle)
    front = gca;
    axis equal
    hold on
    view(-90,0)
end
%% CG Locations 

% CGon = true;
% 
% if CGon
%     if isfield(obj.Controller.AnalysisModules, 'Class2WeightEstimation')
%         C2WEresults = obj.Controller.AnalysisModules.Class2WeightEstimation.Results;
%         if isfield(C2WEresults, 'OEM_CG')
%             CGoem       = C2WEresults.OEM_CG;
%             plot3(CGoem(1), CGoem(2), CGoem(3), 'k.', 'MarkerSize', 20, 'DisplayName', 'CG OEM');
%         end
%         if isfield(C2WEresults, 'CGground')
%             CGground    = C2WEresults.CGground;
%             plot3(CGground(1,1), CGground(1,2), CGground(1,3), 'b.', 'MarkerSize', 20, 'DisplayName', 'CG front max');
%             plot3(CGground(2,1), CGground(2,2), CGground(2,3), 'r.', 'MarkerSize', 20, 'DisplayName', 'CG aft max');
%             legend('CG OEM', 'CG front max', 'CG aft max')
%         end
%     end
% end

%%

for i = 1:length(AllParts)
    CurrentPart = AllParts{i};
        switch class(CurrentPart)
            
            case 'Wing'
                % plot wing outer points
                [X,Y,Z] = CurrentPart.outerPoints;
                % top view
                plot3(top,X,Y,Z,lineColor)
                plot3(top,X,-Y,Z,lineColor)
                plot3(top,X',Y',Z',lineColor)
                plot3(top,X',-Y',Z',lineColor)
                % side view
                plot3(side,X',Y',Z',lineColor)
                plot3(side,X',-Y',Z',lineColor)
                % front view
                plot3(front,X',Y',Z',lineColor)
                plot3(front,X',-Y',Z',lineColor)
                
                
                % plot airfoil lines
                for s = 1:length(CurrentPart.Sections)
                    [X,Y,Z] = getGeometry(CurrentPart.Sections(s));
                    % top view
                    plot3(top,X,Y,Z,lineColor)
                    plot3(top,X,-Y,Z,lineColor)
                    % side view
                    plot3(side,X,Y,Z,lineColor)
                    plot3(side,X,-Y,Z,lineColor)
                    % front view
                    plot3(front,X,Y,Z,lineColor)
                    plot3(front,X,-Y,Z,lineColor)
                end
                
                % plot spar outer lines
                for j = 1:length(CurrentPart.Spars)
                    [X,Y,Z] = CurrentPart.Spars(j).getGeometry;
                    plot3(top,X,Y,Z,auxColor)
                    plot3(front,X,Y,Z,auxColor)
                    
                end
             
            case 'Fuselage'
                % plot fuselage crown and belly curve
                X = CurrentPart.CenterAirfoil(:,1);
                zC = CurrentPart.CenterAirfoil(:,2);
                zB = CurrentPart.CenterAirfoil(:,3);
                Y = zeros(length(X),1);
                
                plot3(side,X,Y,zC,lineColor)
                plot3(side,X,Y,zB,lineColor)
                % close end of fuselage
                plot3(side,[X(end) X(end)],[Y(end) Y(end)],[zC(end) zB(end)],lineColor)
                
                % plot fuselage side curves
                [X,Y,Z] = CurrentPart.getGeometry;
                [yMin, idMin] = min(Y);
                [yMax, idMax] = max(Y);
                [noRow, noCol] = size(Z);
                idMin = (0:noCol-1)*noRow + idMin;
                idMax = (0:noCol-1)*noRow + idMax;
                zMin = Z(idMin);
                zMax = Z(idMax);
                
                plot3(top,X(1,:),yMin,zMin,lineColor);
                plot3(top,X(1,:),yMax,zMax,lineColor);
                % close end of fuselage
                plot3(top,[X(1,end) X(1,end)],[yMin(end) yMax(end)],[zMin(end) zMax(end)],lineColor)
                
                % fuselage cross section at middle X station
                noX = size(X,2);
                plot3(front,X(:,ceil(noX/2)),Y(:,ceil(noX/2)),Z(:,ceil(noX/2)),lineColor)
              
            case 'LandingGear'
                [X,Y,Z] = CurrentPart.getGeometry;
                zPlane = max(Z(:)) - (max(Z(:)) - min(Z(:)))/2;
%                 yPlane = 
                Tyres = CurrentPart.getTyreGeometry;
                for x = 1:size(Tyres,1)
                    for y = 1:size(Tyres,2)
                        xFront = min(Tyres(x,y).X(:));
                        xBack =  max(Tyres(x,y).X(:));
                        yInner = min(Tyres(x,y).Y(:));
                        yOuter =  max(Tyres(x,y).Y(:));
                        zBottom = min(Tyres(x,y).Z(:));
                        zTop =  max(Tyres(x,y).Z(:));
                        
                        plot(top,[xFront xFront xBack xBack xFront],[yInner yOuter yOuter yInner yInner],lineColor)
                        plot3(front,[xFront xFront xFront xFront xFront], [yInner yOuter yOuter yInner yInner],[zBottom,zBottom,zTop,zTop,zBottom],lineColor)
                    
                        % side view
                        r = CurrentPart.TyreDiameter/2;
                        th = 0:pi/20:2*pi;
                        xF = r * cos(th) + (xFront+xBack)/2;
                        zF = r * sin(th) + (zTop+zBottom)/2;
                        yF = yInner * ones(1,length(xF));
                        plot3(side,xF,yF,zF,lineColor)
                    end
                end
                
            case 'Engine'
                [X,Y,Z] = CurrentPart.getGeometry;
                [Xc,Yc,Zc] = CurrentPart.Centerbody.getGeometry;
                X = [X;Xc];
                Y = [Y Yc];
                Z = [Z Zc];
                % top view
                topCur = intersectPlaneSurf([0 0 CurrentPart.Position(3)],[0 0 -1],repmat(X',size(Y,1),1),Y,Z);
                topCur = unique(topCur,'rows');
                k = convhull(topCur(:,1),topCur(:,2));
                plot3(top,topCur(k,1),topCur(k,2),topCur(k,3),lineColor)
                
                %side view
                sideCur = intersectPlaneSurf([0 CurrentPart.Position(2) 0],[0 1 0],repmat(X',size(Y,1),1),Y,Z);
                sideCur = unique(sideCur,'rows');
                k = convhull(sideCur(:,1),sideCur(:,3));
                plot3(side,sideCur(k,1),sideCur(k,2),sideCur(k,3),lineColor)
  
                % front view
                r = CurrentPart.Diameter/2;
                th = 0:pi/20:2*pi;
                yF = r * cos(th) + CurrentPart.Position(2);
                zF = r * sin(th) + CurrentPart.Position(3);
                xF = CurrentPart.Position(1) * ones(1,length(yF));
                plot3(front,xF,yF,zF,lineColor)
                
        end

end

end

