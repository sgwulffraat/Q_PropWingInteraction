function [sparLocations] = getSparLocations(obj)
%GETSPARLOCATIONS Calculates the locations of spars in the wing

if isempty(obj.SparLocations)
    
    obj.getGeometry;
    
    nSections = length(obj.Sections);
    chords = obj.getChords';
    
    spanPos = arrayfun(@(S) S.Position(2),obj.Surface.Sections)';
    LEPosX = arrayfun(@(S) S.Position(1),obj.Surface.Sections)';
    Start=LEPosX;
    if strcmp(obj.Type,'Connector')
        LEPosX=zeros(nSections,1);
        for k = 1:nSections;
        LEPosX(k) = Start(1) + (k-1) * (Start(length(Start))-Start(1))/(nSections-1);
        end
    end
       
    minDistance = obj.Controller.getSetting('MinDistanceSpars');
    minAngle = deg2rad(obj.Controller.getSetting('MinAngleSpars'));
    
    % allocate matrix for maximum possible amount of spars
    sparPositions = nan(nSections,((nSections-2)*4 + 2));
    
    %% Main spars
    
    % First the positions defined with the SparPositions set in the input file
    % are calculated. After this the spar outboard in the outboard trunk is
    % projected on the current section. If this lies within the set bounds
    % this point is favoured instead of the SparPosition.
    
    for i = 1:nSections
        % outboard two sections are defined
        if i >= nSections-1
            sparPositions(i,1:2) = LEPosX(i) + obj.SparPositions.*chords(i);
        else
            for n = 1:2
                % calculate point on current section projected by outboard spar
                xi1 = LEPosX(i+1) + chords(i+1).*obj.SparPositions(n);
                xi2 = LEPosX(i+2) + chords(i+2).*obj.SparPositions(n);
                yi1 = spanPos(i+1);
                yi2 = spanPos(i+2);
                xi = LEPosX(i) + chords(i).*obj.SparPositions(n);
                yi = spanPos(i);
                xp = interp1([yi1 yi2],[xi1 xi2],yi,'linear','extrap');
                
                % different logic for front and rear spar
                switch n
                    % front spar
                    case 1
                        % if projected point lies outside the defined
                        % spar position, use the spar position
                        if xp <= xi
                            sparPositions(i,n) = xi;
                        else
                            % check bounds
                            if (xp - xi) <= (minDistance*chords(i)) || ...
                                    atan2(xp-xi,yi1-yi) <= minAngle
                                sparPositions(i,n) = xp;
                            else
                                sparPositions(i,n) = xi;
                            end
                        end
                        % rear spar
                    case 2
                        % Same procedure as front spar
                        if xp >= xi
                            sparPositions(i,n) = xi;
                        else
                            if (xi - xp) <= (minDistance*chords(i)) || ...
                                    atan2(xi-xp,yi1-yi) <= minAngle
                                sparPositions(i,n) = xp;
                            else
                                sparPositions(i,n) = xi;
                                
                            end
                        end
                end
            end
        end
    end
    
    %% Auxilary spars
    
    % If the projected point lies outside the set bounds, an auxilary spar is
    % create which goes from the root section to section+1.
    
    nextra = 0;
    for i = 1:(nSections-2)
        for n = 1:2
            % calculate points on current section projected by outboard spars
            xi1 = LEPosX(i+1) + chords(i+1).*obj.SparPositions(n);
            xi2 = LEPosX(i+2) + chords(i+2).*obj.SparPositions(n);
            yi1 = spanPos(i+1);
            yi2 = spanPos(i+2);
            xi = LEPosX(i) + chords(i).*obj.SparPositions(n);
            yi = spanPos(i);
            xp = interp1([yi1 yi2],[xi1 xi2],yi,'linear','extrap');
            
            switch n
                % front spar
                case 1
                    % add branching spar if outside limits
                    if (xp - xi) > (minDistance*chords(i)) && ...
                            atan2(xp-xi,yi1-yi) > minAngle
                        nextra = nextra + 1;
                        sparPositions(i,2+nextra) = xp;
                        sparPositions(i+1,2+nextra) = sparPositions(i+1,n);
                    else
                        continue
                    end
                    
                % rear spar
                case 2
                    % Same procedure as front spar
                    if (xi - xp) > (minDistance*chords(i)) && ...
                            atan2(xi-xp,yi1-yi) > minAngle
                        nextra = nextra + 1;
                        sparPositions(i,2+nextra) = xp;
                        sparPositions(i+1,2+nextra) = sparPositions(i+1,n);
                    else
                        continue
                    end
                    
            end
            % interpolate inboard spar locations
            for j = 1:i-1
                sparPositions(j,2+nextra) = interp1(spanPos(i:i+1),...
                    sparPositions(i:i+1,2+nextra),spanPos(j),'linear','extrap');
            end
        end
    end
    
    % remove columns with only NaNs
    remove = false(1,size(sparPositions,2));
    for i = 1:size(sparPositions,2)
        if all(isnan(sparPositions(:,i)))
            remove(i) = true;
        end
    end
    sparPositions(:,remove) = [];
    
    % sort from leading edge to trailing edge by looking at root location
    [~,idx] = sort(sparPositions(1,:));
    sparPositions = sparPositions(:,idx);
    
    sparLocations = (sparPositions - repmat(LEPosX,1,size(sparPositions,2)))./...
        repmat(chords,1,size(sparPositions,2));
    
    sparLocations(sparLocations < obj.SparPositions(1)) = obj.SparPositions(1);
    sparLocations(sparLocations > obj.SparPositions(2)) = obj.SparPositions(2);
    
else
    sparLocations = obj.SparLocations;
    sparLocations(sparLocations == 0) = NaN;
end
end

