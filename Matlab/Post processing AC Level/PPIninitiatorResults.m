clear all
close all

M = 'M06';

%load results
AeroRes = readtable(sprintf('../../Data/Initiator Aero Results/%s/collectedOutputs.xlsx', M));
NonAeroRes = readtable(sprintf('../../Data/Initiator NonAero Results/%s/collectedOutputs.xlsx', M));

NA = false; % check if NA required

%make colour map
map= gray(height(AeroRes));
%[ones(height(results_),1),G',G'];
c = colormap(flipud(map));
c = c(2:end,:);
close

markers = {'x', 'o', '+', '*'};

%----------Compare wing mass aero vs non aero-----------
figure('Name', 'WingMass')
hold on
grid()
for i = 1:height(AeroRes)
    mkr = markers{i};
    scatter(AeroRes.WingMass(i), NonAeroRes.WingMass(i), mkr, 'k')
    name = AeroRes.aircraft{i};
    splt = split(name,'_');
    if length(splt)>3
        phi = str2double(splt{4})/10;
        leg{i} = sprintf('%.1f',phi);
    else
        leg{i} = '0.0';
    end
end

lgd = legend(leg, 'Location', 'southeast');
lgd.Title.String = 'Shaft Power Ratio';

xlabel('Wing Mass [kg] Aero-Propulsive module included' )
ylabel('Wing Mass [kg] Aero-Propulsive module excluded' )

%----------Compare MTOM aero vs non aero-----------
figure('Name', 'MTOM')
hold on
grid()
for i = 1:height(AeroRes)
    mkr = markers{i};
    scatter(AeroRes.MTOM(i), NonAeroRes.MTOM(i), mkr, 'k')
    name = AeroRes.aircraft{i};
    splt = split(name,'_');
    if length(splt)>3
        phi = str2double(splt{4})/10;
        leg{i} = sprintf('%.1f',phi);
    else
        leg{i} = '0.0';
    end
end

lgd = legend(leg, 'Location', 'southeast');
lgd.Title.String = 'Shaft Power Ratio';
lgd.Title.String = 'Shaft Power Ratio';
xlabel('MTOM in tons[kg] full aerodynamic wing' )
ylabel('MTOM in tons [kg] clean areodynmaic wing' )


%--------Wing mass vs phi ------
figure('Name', 'WingMass_phi', 'Position', [494,521,740,381])
hold on
grid()
for i = 1:height(AeroRes)
    name = AeroRes.aircraft{i};
    splt = split(name,'_');
    if length(splt)>3
        phi(i) = str2double(splt{4})/10;
    else
        phi(i) = 0;
    end
    NAWingMass(i) = NonAeroRes.WingMass(i);
    AWingMass(i) = AeroRes.WingMass(i);
end

scatter(phi, NAWingMass, 'x', 'k')
scatter(phi, AWingMass, 'o', 'k')

lgd = legend({'Excluded', 'Included'}, 'Location', 'southeast');
lgd.Title.String = 'Aero-Propulsive Module';

xlabel('Shaft power ratio [-]' )
ylabel('Wing Mass [kg]' )


%--------MTOM vs phi -------
figure('Name', 'MTOM_phi', 'Position', [494,521,740,381])
hold on
grid()
for i = 1:height(AeroRes)
    name = AeroRes.aircraft{i};
    splt = split(name,'_');
    if length(splt)>3
        phi(i) = str2double(splt{4})/10;
    else
        phi(i) = 0;
    end
    NAMTOM(i) = NonAeroRes.MTOM(i);
    AMTOM(i) = AeroRes.MTOM(i);
end

scatter(phi, NAMTOM, 'x', 'k')
scatter(phi, AMTOM, 'o', 'k')

lgd = legend({'Excluded', 'Included'}, 'Location', 'southeast');
lgd.Title.String = 'Aero-Propulsive Module';

xlabel('Shaft power ratio [-]' )
ylabel('MTOM [tons]' )


%--------Propulsion mass vs phi -------
figure('Name', 'PSMAss_phi', 'Position', [494,521,740,381])
hold on
grid()
for i = 1:height(AeroRes)
    name = AeroRes.aircraft{i};
    splt = split(name,'_');
    if length(splt)>3
        phi(i) = str2double(splt{4})/10;
    else
        phi(i) = 0;
    end
    NAMass(i) = NonAeroRes.PropulsionSystemMass(i);
    AMass(i) = AeroRes.PropulsionSystemMass(i);
end

scatter(phi, NAMass, 'x', 'k')
scatter(phi, AMass, 'o', 'k')

lgd = legend({'Excluded', 'Included'}, 'Location', 'southeast');
lgd.Title.String = 'Aero-Propulsive Module';

xlabel('Shaft power ratio [-]' )
ylabel('Propulsion System Mass [kg]' )

%% plot front view of designs

figure('Name', 'FrontView')
hold on
axis equal

cm = gray(5);
c = cm(1:end-1, :);
c(:,4) = [0.8 0.8 0.8 0.8];
%c = flip(c);
line = {'-'	'--' ':' '-'};

viscircles([0 0], AeroRes.FuselageDiameter(1)/2, 'LineStyle','--', 'Color','k')
for i = flip(1:height(AeroRes))
    R = AeroRes(i,:);
    span = R.WingSpan;
    plot([-0.1*R.MainPropDiameter span], [0 0], 'color', c(i,:), 'LineWidth', 2)
    loc = R.WingSpan *0.25;
    viscircles([loc 0], R.MainPropDiameter/2, 'color', c(i,:), 'LineWidth', 0.5, 'LineStyle', line{i})
    %viscircles([-loc 0], R.MainPropDiameter/2)
    viscircles([span 0], R.ElectPropDiameter/2, 'color', c(i,:),'LineWidth', 0.5, 'LineStyle',line{i})
    %viscircles([-span 0], R.ElectPropDiameter)

end

xlim([0 36])
ylim([-5 5])
xlabel('y [m]')
ylabel('z [m]')



%% save figures
folder = sprintf('figures/InitiatorAnalyses/%s/', M);

if ~exist(folder)
    mkdir(folder);
end

% get list of all figures
base = get(0,'Children');
for i = 1:length(base)
    handle = base(i);

    % Fig file
    savefig(handle, strcat([folder,'/',handle.Name,'.fig'])); 
    % PNG file
    saveas(handle, strcat([folder,'/',handle.Name,'.png'])); 
    % EPS file
    saveas(handle,strcat([folder,'/',handle.Name,'.eps']), 'epsc');

end

diffMTOM = (NonAeroRes.MTOM - AeroRes.MTOM)./ NonAeroRes.MTOM*100;
diffWingMass = (NonAeroRes.WingMass - AeroRes.WingMass)./ NonAeroRes.WingMass*100;

(AeroRes.WingMass(1) - AeroRes.WingMass(2))/ AeroRes.WingMass(1)*100
(AeroRes.WingMass(1) - AeroRes.WingMass(3))/ AeroRes.WingMass(1)*100
 (AeroRes.WingMass(1) - AeroRes.WingMass(4))/ AeroRes.WingMass(1)*100
 
 for i = 2:4
 Adiff(i) =(AeroRes.MTOM(1) - AeroRes.MTOM(i))./AeroRes.MTOM(1)*100;
 NAdiff(i) =(NonAeroRes.MTOM(1) - NonAeroRes.MTOM(i))./NonAeroRes.MTOM(1)*100;
 end
