function beams = createBeams(self)
beamSections = [self.Trunks.BeamSections];
beams = aswe.Beam.empty;

E = self.BeamElasticModulus;
G = self.BeamShearModulus;

for idx = 1:length(beamSections)
    section = beamSections(idx);
    
    nodes = self.Nodes(idx:idx+1);
    
    area = section.Area;
    I = section.SecondAreaMoment;
    [ax,Ip] = eig(I);
    
    Iy = Ip(1,1);
    Iz = Ip(2,2);
    
    yAxis = ax(:,1);
    % Make axis positive (makes angle more intuitive)
    if yAxis(1) < 0
        yAxis = yAxis * -1;
    end
    
    % Beam orientation angle
    angle = atan2(yAxis(2),yAxis(1));
    k = section.TimoshenkoK;
    
    beams(idx) = aswe.Beam('Nodes', nodes, 'Area', area, ...
        'ElasticModulus', E, 'ShearModulus', G, ...
        'Iy', Iy, 'Iz', Iz, 'Ky', k(1), 'Kz', k(2), 'Orientation', angle);
end
end
