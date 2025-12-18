function [ AeroDistributionData ] = CreateAeroDistribution( AeroData, AllParts, AllShortNames )
%% Generate the AeroDistributionData using the aerodynamic data of surfaces
% AeroSurfacesNames = fieldnames(AeroData.SurfaceData);
AeroSurfaces = AeroData.DesignCruise.Cruise.Surfaces;
AeroSurfacesNames = fieldnames(AeroSurfaces);

for i = 1:length(AllParts)
    CurrentPart = AllParts{i};
    if ismember(AllShortNames{i},AeroSurfacesNames)
        % Determine the position on which the part is attached to the beam
        switch class(CurrentPart)
            case 'Fuselage'
                XBeam = [0 CurrentPart.Length]+CurrentPart.Position(1);
            case 'Wing'
                Location = removeSpaces(CurrentPart.Location);
                ConnectedPart = AllParts{strcmp(Location,AllShortNames)};  
                if isa(ConnectedPart,'Fuselage')
                    XBeam = FuselageWeightEstimation.SparsX(CurrentPart);
                else
                    XBeam = FuselageWeightEstimation.SparsX(ConnectedPart);
                end
            case 'Connector'
                Location = removeSpaces(CurrentPart.FromPart.Name);
                ConnectedPart = AllParts{strcmp(Location,AllShortNames)};
                XBeam = FuselageWeightEstimation.SparsX(ConnectedPart);
            case 'Engine'
                Location = removeSpaces(CurrentPart.Location);
                ConnectedPart = AllParts{strcmp(Location,AllShortNames)};
                if isa(ConnectedPart,'Fuselage')
                    XBeam = FuselageWeightEstimation.SparsX(CurrentPart);
                else
                    XBeam = FuselageWeightEstimation.SparsX(ConnectedPart);
                end
        end
        % L = AeroData.SurfaceData.(AllShortNames{i}).CL * ...
            % AeroData.Totals.Sref * AeroData.Totals.DynamicPressure;
        % M = AeroData.SurfaceData.(AllShortNames{i}).Cm * ...
            % AeroData.Totals.Sref * AeroData.Totals.Cref * AeroData.Totals.DynamicPressure;
			
		% If the part is a lift fuselage, symmetric wing or a connector,
        % the aerodynamic data should be multiplied by a factor two. The
        % connector is assumed to be symmetric
        % Also vertical tails
        if (isa(CurrentPart,'Fuselage') && CurrentPart.LiftingBody) || (isprop(CurrentPart,'Symmetric') && CurrentPart.Symmetric) || isa(CurrentPart,'Connector')
            scaling  = 2;
        elseif strcmp(CurrentPart.Type, 'VerticalTail')
            nTailsInAeroData = 0;
            nTails = 0;
            for idx = 1:length(AllParts)
                if strcmp(AllParts{idx}.Type, 'VerticalTail')
                    nTails = nTails + 1;
                    if any(strcmp(AllShortNames{idx}, AeroSurfacesNames))
                        nTailsInAeroData = nTailsInAeroData + 1;
                    end
                end
            end
            scaling = nTails / nTailsInAeroData;
        else
            scaling = 1;
        end
        
        AeroDistributionData.(AllShortNames{i}).Lift   = AeroSurfaces.(AllShortNames{i}).L * scaling;
        AeroDistributionData.(AllShortNames{i}).Moment = AeroSurfaces.(AllShortNames{i}).M * scaling;
        AeroDistributionData.(AllShortNames{i}).Position = min(XBeam);
        AeroDistributionData.(AllShortNames{i}).Type = 'Point';
    end
    
end



end