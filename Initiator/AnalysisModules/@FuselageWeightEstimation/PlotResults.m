function [ ] = PlotResults( obj )

    Results = obj.Results;
       
    %% Weight Pie Chart
    MassBreakDown = Results.MassBreakdown;

    pieValues = [];
    pieLabels = {};
    
    addnames = fieldnames(MassBreakDown.Additional);
    for i = 1:length(addnames)
        pieValues(i) = MassBreakDown.Additional.(addnames{i});
        pieLabels{end+1} = strcat(addnames{i}, ': ');
    end
    primnames = fieldnames(MassBreakDown.PrimaryStructure);
    for j = 1:length(primnames)
        k = j + i;
        pieValues(k) = MassBreakDown.PrimaryStructure.(primnames{j});
        pieLabels{end+1} = strcat(primnames{j}, ': ');
    end
    
    pieLabels(pieValues == 0) = [];
    pieValues(pieValues == 0) = [];
    
    obj.Controller.getFigure(104);
    clf
    set(gca,'fontsize',12)
    h = pie(pieValues);
    
    hText = findobj(h,'Type','text'); % text object handles
    percentValues = get(hText,'String'); % percent values

    combinedstrings = strcat(pieLabels',percentValues); % strings and percent values

    oldExtents_cell = get(hText,'Extent'); % cell array
    oldExtents = cell2mat(oldExtents_cell); % numeric array

    for i=1:length(combinedstrings)
        hText(i).String = combinedstrings(i);
    end

    newExtents_cell = get(hText,'Extent'); % cell array
    newExtents = cell2mat(newExtents_cell); % numeric array
    width_change = newExtents(:,3)-oldExtents(:,3);

    signValues = sign(oldExtents(:,1));
    offset = signValues.*(width_change/2);

    textPositions_cell = get(hText,{'Position'}); % cell array
    textPositions = cell2mat(textPositions_cell); % numeric array
    textPositions(:,1) = textPositions(:,1) + offset; % add offset

    for i=1:length(textPositions)
        hText(i).Position = textPositions(i,:);
    end
    
    %% Shearflow and stress diagrams
    [~, Thickness] = getLongitudinalLoadsMembers( obj, obj.Results.Additional.SmearedThickness );

    %Thickness = obj.Results.Additional.SmearedThickness;
    PlotShear = Thickness.PlotShear;
    PlotBooms = Thickness.PlotBooms;
    PlotStress = Thickness.PlotStress;
    
    numPanTotal = 0;
    numPanQlt450 = 0;
    obj.Controller.getFigure(105);
    clf
    hold on
    for i=1:length(PlotShear)
        cursect = PlotBooms{i};
        curcell = PlotShear{i};
        surf(cursect{1}, cursect{2}, cursect{3}, curcell{1},'EdgeColor','none');
        numPanTotal = numPanTotal + length(curcell{1});
        numPanQlt450 = numPanQlt450 + sum(curcell{1}(:,1) >= 450000);
    end
    axis equal
    colorbar
    xlabel('X position [m]')
    ylabel('Y position [m]')
    zlabel('Z position [m]')
    title('Shear flow [N/m] in fuselage skin')
    
    fprintf('Total amount of panels: %d \n', numPanTotal)
    fprintf('With shearflow > 450 kN/m: %d \n', numPanQlt450)

    obj.Controller.getFigure(106);
    clf
    hold on
    for i=1:length(PlotStress)
        cursect = PlotBooms{i};
        curcell = PlotStress{i};
        surf(cursect{1}, cursect{2}, cursect{3}, curcell{1},'EdgeColor','none');
    end
    axis equal
    colorbar
    xlabel('X position [m]')
    ylabel('Y position [m]')
    zlabel('Z position [m]')
    title('Boom stress [N/m^2]')
    
    %% Thickness Distributions
    Sections = obj.Sections;
    r1 = Sections.r1';
    r2 = Sections.r2';
    r3 = Sections.r3';
    r1CenterSections = obj.AvgValues(r1);
    r2CenterSections = obj.AvgValues(r2);
    r3CenterSections = obj.AvgValues(r3);

    a1CenterSections = obj.AvgValues(Sections.a1)';
    a2CenterSections = obj.AvgValues(Sections.a2)';
    a3CenterSections = obj.AvgValues(Sections.a3)';
    NBoomsArc1 = ceil(2*a1CenterSections.*r1CenterSections./Thickness.Arc1.p);
    NBoomsArc2 = ceil(a2CenterSections.*r2CenterSections./Thickness.Arc2.p);
    NBoomsArc3 = ceil(2*a3CenterSections.*r3CenterSections./Thickness.Arc3.p);
    NBoomsArc1HalfSection = ceil(NBoomsArc1/2) - 1; % 1 less because it's double with arc 2
    NBoomsArc3HalfSection = ceil(NBoomsArc3/2) - 1; % 1 less because it's double with arc 2
    
    obj.Controller.getFigure(107);
    clf
    set(gca,'fontsize',12)
    subplot(3,1,1)
    hold on
    for i=1:length(r1CenterSections)
        cursect = PlotBooms{i};
        skin1 = repmat(Thickness.Arc1.Skin(i)*1000, NBoomsArc1HalfSection(i), 2);
        skin2 = repmat(Thickness.Arc2.Skin(i)*1000, NBoomsArc2(i), 2);
        skin3 = repmat(Thickness.Arc3.Skin(i)*1000, NBoomsArc3HalfSection(i), 2);
        C = [skin1;skin2;skin3];
        if mod(NBoomsArc3(i),2) == 0 % Even number of booms in arc 3: none in symmetry plane
            C = [C;flipud(skin3)];
        else
            C = [C;flipud(skin3(1:end-1,:))];
        end
        C = [C; flipud(skin2)];
        if mod(NBoomsArc1(i),2) == 0 % Even number of booms in arc 1: none in symmetry plane
            C = [C;flipud(skin1)];
        else
            C = [C;flipud(skin1(2:end,:))];
        end
        if abs(size(C,1) - size(cursect{2},1)) > 1
            warning('Thats strange!')
        end
        surf(cursect{1}, cursect{2}, cursect{3}, C,'EdgeColor','none');
    end
    axis equal
    colorbar
    xlabel('X position [m]')
    ylabel('Y position [m]')
    zlabel('Z position [m]')
    title('Skin thickness [mm]')
    %-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%
    subplot(3,1,2)
    hold on
    for i=1:length(r1CenterSections)
        cursect = PlotBooms{i};
        skin1 = repmat(Thickness.Arc1.Stringer(i)*1000, NBoomsArc1HalfSection(i), 2);
        skin2 = repmat(Thickness.Arc2.Stringer(i)*1000, NBoomsArc2(i), 2);
        skin3 = repmat(Thickness.Arc3.Stringer(i)*1000, NBoomsArc3HalfSection(i), 2);
        C = [skin1;skin2;skin3];
        if mod(NBoomsArc3(i),2) == 0 % Even number of booms in arc 3: none in symmetry plane
            C = [C;flipud(skin3)];
        else
            C = [C;flipud(skin3(1:end-1,:))];
        end
        C = [C; flipud(skin2)];
        if mod(NBoomsArc1(i),2) == 0 % Even number of booms in arc 1: none in symmetry plane
            C = [C;flipud(skin1)];
        else
            C = [C;flipud(skin1(2:end,:))];
        end
        surf(cursect{1}, cursect{2}, cursect{3}, C,'EdgeColor','none');
    end
    axis equal
    colorbar
    xlabel('X position [m]')
    ylabel('Y position [m]')
    zlabel('Z position [m]')
    title('Stringer smeared thickness [mm]')
    %-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%
    subplot(3,1,3)
    hold on
    for i=1:length(r1CenterSections)
        cursect = PlotBooms{i};
        skin1 = repmat(Thickness.Arc1.Frame(i)*1000, NBoomsArc1HalfSection(i), 2);
        skin2 = repmat(Thickness.Arc2.Frame(i)*1000, NBoomsArc2(i), 2);
        skin3 = repmat(Thickness.Arc3.Frame(i)*1000, NBoomsArc3HalfSection(i), 2);
        C = [skin1;skin2;skin3];
        if mod(NBoomsArc3(i),2) == 0 % Even number of booms in arc 3: none in symmetry plane
            C = [C;flipud(skin3)];
        else
            C = [C;flipud(skin3(1:end-1,:))];
        end
        C = [C; flipud(skin2)];
        if mod(NBoomsArc1(i),2) == 0 % Even number of booms in arc 1: none in symmetry plane
            C = [C;flipud(skin1)];
        else
            C = [C;flipud(skin1(2:end,:))];
        end
        surf(cursect{1}, cursect{2}, cursect{3}, C,'EdgeColor','none');
    end
    axis equal
    colorbar
    xlabel('X position [m]')
    ylabel('Y position [m]')
    zlabel('Z position [m]')
    title('Frame smeared thickness [mm]')
    
%     obj.Controller.getFigure;
%     hold on
%     for i=1:length(r1CenterSections)
%         cursect = PlotBooms{i};
%         skin1 = repmat((Thickness.Arc1.Stringer(i)+...
%             Thickness.Arc1.Frame(i)+...
%             Thickness.Arc1.Skin(i))*1000, NBoomsArc1HalfSection(i), 2);
%         skin2 = repmat((Thickness.Arc2.Stringer(i)+...
%             Thickness.Arc2.Frame(i)+...
%             Thickness.Arc2.Skin(i))*1000, NBoomsArc2(i), 2);
%         skin3 = repmat((Thickness.Arc3.Stringer(i)+...
%             Thickness.Arc3.Frame(i)+...
%             Thickness.Arc3.Skin(i))*1000, NBoomsArc3HalfSection(i), 2);
%         C = [skin1;skin2;skin3];
%         if mod(NBoomsArc3(i),2) == 0 % Even number of booms in arc 3: none in symmetry plane
%             C = [C;flipud(skin3)];
%         else
%             C = [C;flipud(skin3(1:end-1,:))];
%         end
%         C = [C; flipud(skin2)];
%         if mod(NBoomsArc1(i),2) == 0 % Even number of booms in arc 1: none in symmetry plane
%             C = [C;flipud(skin1)];
%         else
%             C = [C;flipud(skin1(2:end,:))];
%         end
%         surf(cursect{1}, cursect{2}, cursect{3}, C);
%     end
%     axis equal
%     colorbar
%     xlabel('X position [m]')
%     ylabel('Y position [m]')
%     zlabel('Z position [m]')
%     title('Total smeared thickness [mm]')
    
end

