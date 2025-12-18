function [foils] = tornadoFoils(obj,WingObj)
%TORNADOFOILS Returns airfoil data for usage by TornadoVLM

N = length(WingObj.Sections) - 1;

interPoints = obj.Controller.getSetting('TornadoAirfoilPoints');
if isnan(interPoints)
    interPoints = 100;
end
interPoints = interPoints - 2;

foils = cell(N,2);
for i = 1:N
    for j = 1:2
        AF = WingObj.Sections(i+j-1);
        [Upper,Lower] = AF.resampleAirfoil(interPoints);
        Xi = [Upper(:,1); Lower(:,1)];
        Zi = [Upper(:,2); Lower(:,2)];
        
        % make input so that Tornado accepts
        afMatrix = [Xi Zi];
        ind = floor(size(afMatrix,1)/2);
        afMatrix(1:ind,:) = flipud(afMatrix(1:ind,:));
        afMatrix = [ind+1 ind+1; 0 0; afMatrix(1:ind,:); 0 0; afMatrix(ind+1:end,:)];
        foils{i,j} = afMatrix;
    end
end
end

