function [AreaDist,xs] = ADnew(part)

[x,y,z] = part.getGeometry;

% figure()
% surf(x,y,z)
% hold on
% axis equal
% ax = gca;               % get the current axis
% ax.Clipping = 'off';    % turn clipping off

xs = linspace(min(min(x)),max(max(x)),50);

if isa(part,'Fuselage')
    for i = 1:length(xs)
        pts = intersectPlaneSurf([xs(i) 0 0],[1 0 0],x,y,z);
        ptsU = [];
        ptsU = uniquetol(pts,1e-12,'ByRows',true,'DataScale', 1);
        if ~isempty(ptsU) && size(ptsU,1)>2
            %             srted = sortCrossSectionPts(ptsU);
            k = convhull(ptsU(:,2:3));
            srted = ptsU(k,:);
        else
            srted = double.empty(0,3);
        end
        
        AreaDist(i) = polyarea(srted(:,2),srted(:,3));
        %         plotlist(srted,'r')
    end
    
elseif isa(part,'Wing')
    switch part.Type
        case 'HorizontalTail'
            id = find(y(1,:)==0,1,'first');
            x = x(:,1:id); y = y(:,1:id); z = z(:,1:id);
            id = ceil(size(x,1)/2);
            if mod(size(x,1),2) == 0
                endId = id + 1;
            else
                endId = id;
            end
            x = [rot90(x(1:id,:),2) x(endId:end,:)]';
            y = [rot90(y(1:id,:),2) y(endId:end,:)]';
            z = [rot90(z(1:id,:),2) z(endId:end,:)]';
            
            for i = 1:length(xs)
                pts = intersectPlaneSurf([xs(i) 0 0],[1 0 0],x,y,z);
                ptsU = [];
                %ptsU = uniquetol(pts,1e-6,'ByRows',true);
                ptsU = uniquetol(pts,1e-6,'ByRows',true,'DataScale',[1 1 1]);
                if ~isempty(ptsU) && size(ptsU,1)>1
                    try
                        k = convhull(ptsU(:,2:3));
                        srted = ptsU(k,:);
                    catch
                        warning('Convhull failed, skipping section')
                        srted = double.empty(0,3);
                    end
                else
                    srted = double.empty(0,3);
                end
                
                AreaDist(i) = 2*polyarea(srted(:,2),srted(:,3));
%                 plotlist(srted,'r')
            end
        case 'VerticalTail'
            id = ceil(size(x,1)/2);
            if mod(size(x,1),2) == 0
                endId = id + 1;
            else
                endId = id;
            end
            x = [x(1:id,:) rot90(x(endId:end,:),2)]';
            y = [y(1:id,:) rot90(y(endId:end,:),2)]';
            z = [z(1:id,:) rot90(z(endId:end,:),2)]';
            for i = 1:length(xs)
                pts = intersectPlaneSurf([xs(i) 0 0],[1 0 0],x,y,z);
                ptsU = [];
                % ptsU = uniquetol(pts,1e-6,'ByRows',true);
                ptsU = uniquetol(pts,1e-6,'ByRows',true,'DataScale',[1 1 1]);
                if ~isempty(ptsU) && size(ptsU,1)>2
                    try
                        k = convhull(ptsU(:,2:3));
                        srted = ptsU(k,:);
                    catch
                        warning('Convhull failed, skipping section')
                        srted = double.empty(0,3);
                    end
                else
                    srted = double.empty(0,3);
                end
                
                AreaDist(i) = polyarea(srted(:,2),srted(:,3));
                %                 plotlist(srted,'r')
            end
    end
    
elseif isa(part,'Revolution')
    for i = 1:length(xs)
        pts = intersectPlaneSurf([xs(i) 0 0],[1 0 0],x,y,z);
        ptsU = [];
        %ptsU = uniquetol(pts,1e-6,'ByRows',true);
        ptsU = uniquetol(pts,1e-6,'ByRows',true,'DataScale',[1 1 1]);
        if ~isempty(ptsU) && size(ptsU,1)>2
            k = convhull(ptsU(:,2:3));
            srtedOuter = ptsU(k,:);
            ptsU(k,:) = [];
            if ~isempty(ptsU)
                l = convhull(ptsU(:,2:3));
                srtedInner = ptsU(l,:);
            else
                srtedInner = srtedOuter;
            end
        else
            srtedOuter = double.empty(0,3);
            srtedInner = double.empty(0,3);
        end
        AreaOuter = polyarea(srtedOuter(:,2),srtedOuter(:,3));
        AreaInner = polyarea(srtedInner(:,2),srtedInner(:,3));
        AreaDist(i) = AreaOuter - AreaInner;
        %         plotlist(srtedOuter,'r')
        %         plotlist(srtedInner,'b')
        
    end
elseif isa(part,'Pylon')
    id = ceil(size(x,1)/2);
    if mod(size(x,1),2) == 0
        endId = id + 1;
    else
        endId = id;
    end
    x = [x(1:id,:) rot90(x(endId:end,:),2)]';
    y = [y(1:id,:) rot90(y(endId:end,:),2)]';
    z = [z(1:id,:) rot90(z(endId:end,:),2)]';
    for i = 1:length(xs)
        pts = intersectPlaneSurf([xs(i) 0 0],[1 0 0],x,y,z);
        ptsU = [];
        %ptsU = uniquetol(pts,1e-6,'ByRows',true);
        ptsU = uniquetol(pts,1e-6,'ByRows',true,'DataScale',[1 1 1]);
        if ~isempty(ptsU) && size(ptsU,1)>2
            try
                k = convhull(ptsU(:,2:3));
                srted = ptsU(k,:);
            catch
                warning('Convhull failed, skipping section')
                srted = double.empty(0,3);
            end
        else
            srted = double.empty(0,3);
        end
        
        AreaDist(i) = polyarea(srted(:,2),srted(:,3));
        %         plotlist(srted,'r')
    end
else
    AreaDist =[];
end
% figure()
% plot(xs,AreaDist)
end
