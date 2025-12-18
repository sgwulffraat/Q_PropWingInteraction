function positionDorsalFin(obj)

% Position dorsal fin
DorsalFins = obj.Aircraft.findPart('DorsalFin',true);
if ~isempty(DorsalFins)
            
    Fuselage = obj.Aircraft.findPart('Fuselage');
    VerticalTail = obj.Aircraft.findPart('VerticalTail',true);
    
    if length(DorsalFins)~=length(VerticalTail)
        error('Not equal number of dorsal fins as vertical tails!')
    end

    for i = 1:length(DorsalFins); 

        % Position of dorsal fin is defined by the intersection of 
        % the vertical tail leading edge with the top of the fuselage.
        CA = Fuselage.CenterAirfoil;
        [xVT,~,zVT] = VerticalTail{i}.outerPoints;
        [xPosition,zPosition] = polyxpoly(CA(:,1),CA(:,2),xVT(1,:),zVT(1,:));

        DorsalFins{i}.Position(1) = xPosition;
        DorsalFins{i}.Position(2) = 0;
        DorsalFins{i}.Position(3) = zPosition;

        % Point on fuselage where dorsal fin starts (upstream)
        CA = Fuselage.CenterAirfoil;
        ForwardTip = interp1(CA(:,1),CA(:,2),xPosition-DorsalFins{i}.RootChord); % in fuselage frame
        ForwardTip = ForwardTip - DorsalFins{i}.Position(3); % dorsal fin frame
        DorsalFins{i}.ForwardTip = [-DorsalFins{i}.RootChord,0,ForwardTip];

        % Point on leading edge vertical tail where dorsal fin ends (downstream)
        xLEdorsal = [0, cosd(DorsalFins{i}.SweepLE)*100] - DorsalFins{i}.RootChord;
        zLEdorsal = [0, sind(DorsalFins{i}.SweepLE)*100] + ForwardTip;
        xVTLE = xVT(1,:)-DorsalFins{i}.Position(1);
        zVTLE = zVT(1,:)-DorsalFins{i}.Position(3);
        [xBackwardTip,zBackwardTip] = polyxpoly(xLEdorsal,zLEdorsal,xVTLE,zVTLE);
        DorsalFins{i}.BackwardTip = [xBackwardTip,0,zBackwardTip];

        DorsalFins{i}.Location = 'Fuselage';
        DorsalFins{i}.Orientation = [0 0 0];
    end   
end

end