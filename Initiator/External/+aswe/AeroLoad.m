classdef AeroLoad < aswe.Load
    %AEROLOAD Description of the class
    properties
        ChordFraction (1,1) double = 0.25
        Eta
        Lift
        Drag
        PitchMoment
    end
    
    properties (Dependent)
        DynamicPressure
    end
    
    methods
        function self = AeroLoad(varargin)
            self = self@aswe.Load(varargin{:});
        end
        
        function loads = calculateNodalLoads(self, nodes)
            etas = self.Eta(:);
            
            leLocations = self.Surface.LeLocations;
            sectionEtas = self.Surface.SectionEtas;
            
            leLocAtEta = interp1(sectionEtas,leLocations,etas);
            chordAtEta = interp1(sectionEtas,self.Surface.Chords,etas);
            
            nodeLocations = aswe.Load.getNodeLocations(nodes);
            nodeDist = [0;cumsum(sqrt(sum(diff(nodeLocations).^2,2)))];
            nodeEtas = nodeDist/nodeDist(end);
            
            nodeLocAtEta = interp1(nodeEtas,nodeLocations,etas);
            
            loadLocations = (leLocAtEta + ...
                chordAtEta*self.ChordFraction*self.Surface.FlowDirection);
            streamwiseOffset = dot(loadLocations - nodeLocAtEta,...
                repmat(self.Surface.FlowDirection,size(nodeLocAtEta,1),1),2);
            
            normals = self.Surface.Normals;
            etaNormalDirections = zeros(size(loadLocations));
            for idx = 1:length(etas)
                sIdx = find(sectionEtas<=etas(idx),1,'last');
                if sIdx <= size(normals,1)
                    normalDir = normals(sIdx,:);
                else
                    normalDir = normals(end,:);
                end
                etaNormalDirections(idx,:) = normalDir;
            end
            
            surfaceForces = [self.Drag(:) zeros(length(self.Eta),1) self.Lift(:)];
            surfaceMoments = [zeros(length(self.Eta),1) self.PitchMoment(:) zeros(length(self.Eta),1)];
            
            surfaceMoments(:,2) = surfaceMoments(:,2) + streamwiseOffset .* surfaceForces(:,3);
            
            etaForces = zeros(size(surfaceForces));
            etaMoments = zeros(size(surfaceMoments));
            
            for idx = 1:length(etas)
                xDir = self.Surface.FlowDirection;
                zDir = etaNormalDirections(idx,:);
                yDir = cross(zDir,xDir);
                T = I3.Vector2dcm(xDir,yDir);
                etaForces(idx,:) = T'*surfaceForces(idx,:)';
                etaMoments(idx,:) = T'*surfaceMoments(idx,:)';
            end
            
            etaSpans = [0;diff(etas)]/2+[diff(etas);0]/2;
            nodeSpans = [0;diff(nodeEtas)]/2+[diff(nodeEtas);0]/2;
            
            specificForces = etaForces ./ etaSpans;
            specificMoments = etaMoments ./ etaSpans;

            forces = interp1(etas,specificForces,nodeEtas) .* nodeSpans;
            forces(isnan(forces)) = 0;
            moments = interp1(etas,specificMoments,nodeEtas) .* nodeSpans;
            moments(isnan(moments)) = 0;
            
            loads = aswe.Load.createLoads(nodes, forces, moments);
        end
    end
end
