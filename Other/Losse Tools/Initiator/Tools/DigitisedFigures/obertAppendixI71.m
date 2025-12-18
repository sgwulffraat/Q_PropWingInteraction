function qVqKFV = obertAppendixI71(flapAngle,slatAngle,AoA,NenginesFuse)
% Dynamic pressure ratio and lift carry-over factor for the vertical
% tailplane on the fuselage
% K_FV            % Fuselage-vertical tailplane lift carry-over effect
% q_V             % Average dynamic pressure at the vertical tailplane
% q               % Free-stream dynamic pressure, 1/2 rho V^2
% From Obert: Static Directional Stability and Control of Transport
% Aircraft, Appendix I-71
% Valid for angle of attack between 0 and 16 degrees, no data available for higher
% angles of attack

if  flapAngle < 10
    if slatAngle < 5
        if AoA < 9
            qVqKFV = 0.0039*AoA + 0.94;
        elseif AoA < 11
            qVqKFV = 0.0406*AoA^2 - 0.7407*AoA + 4.3555;
        else
            error('the equations used are not valid for this combination of AoA and flap angles, see Obert I-71')
        end
    else
        if NenginesFuse > 0
            if AoA < 14
                qVqKFV = 0.0032*AoA + 0.96;
            else
                qVqKFV = 0.0391*AoA^2 - 1.1089*AoA + 8.871;
            end
        else
            if AoA < 14
                qVqKFV = 0.0014*AoA + 0.955;
            else
                qVqKFV = 0.02995*AoA^3 - 1.28713*AoA^2 + 18.44824*AoA - 87.21689;
            end
        end
    end
elseif flapAngle < 25
    qVqKFV = 0.0018*AoA + 0.9532;
else
    if NenginesFuse == 0
        qVqKFV = 0.0025*AoA + 0.96;
    else
        qVqKFV = 0.0036*AoA + 1.005;
    end
end

end