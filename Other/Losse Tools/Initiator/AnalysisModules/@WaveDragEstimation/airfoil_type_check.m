function airfoil_type=airfoil_type_check(Wing,obj)
% Determine type of airfoil, to select correct wave drag estimation method.

if isfield(obj.Aircraft.ConfigurationParameters,'SupercriticalAirfoil')
    airfoil_type='SC(2)';
else
    SC=false(1,length(Wing.Sections));
    for i=1:length(Wing.Sections)
        % Check for rear loaded airfoil
        Shared = formatAirfoil(Wing.Sections(i));
        Chord = Shared(end,1);
        
        id = find(Shared(:,1) > 0.1*Chord);
        lowerFit = csaps(Shared(id,1),Shared(id,3),0.99); % smoothed 99 percent
        lowerGradient = fnder(lowerFit,1);
        lowerCurvature = fnder(lowerFit,2);
        
        check1 = fnval(lowerCurvature,Chord*0.90) <= 0; % trailing edge cusp check
        check2 = fnval(lowerCurvature,Chord*0.45) >= 0; % lower side curvature
        check3 = fnval(lowerGradient,Chord*0.95) < 0; % lower side, trailing edge
        
        if all([check1,check2,check3])
            SC(i) = true;
        end
    end
    if any(SC)
        airfoil_type='SC(2)';
    else
        airfoil_type='Conventional';
    end
end

end