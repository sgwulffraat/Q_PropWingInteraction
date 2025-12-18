function handle = plotSection(obj,Sections,w,h,restore,subplots)
% Plots a cross-section, or multiple.

if ~exist('restore','var')
    restore = false;
end

if ~exist('subplots','var')
    subplots = true;
end

% Plot a list of sections or a single one
if length(Sections) > 1 % cell array of sections
    handle = obj.Controller.getFigure(70);
    if subplots
        handle1 = subplot(2,2,[1,2]);
        cla(handle1)
    end
    for i = 1:length(Sections)
        plotter(Sections{i},true,70,restore,subplots)
    end
elseif isstruct(Sections) && isfield(Sections,'x0') % struct of sections
    fn = fieldnames(Sections);
    CellSection = struct2cell(Sections);
    if length(Sections.x0)>1
        if subplots
            handle1 = subplot(2,2,[1,2]);
            cla(handle1)
        end
        for i = 1:length(Sections.x0)
            SingleSection = struct;
            for j = 1:length(fn);
                name = fn{j};
                SingleSection.(name) = CellSection{j}(i);
            end
            plotter(SingleSection,true,70,restore,subplots)
        end
    else
        for j = 1:length(fn);
            name = fn{j};
            SingleSection.(name) = CellSection{j};
        end
        plotter(SingleSection,false,75,restore,subplots)
    end
else
    plotter(Sections,false,75,restore,subplots)
end

% Constraints used in optimization
if exist('h','var')
    hold on
    plot(w,h,'-o')
    hold off
end


end

function plotter(Section,Depth,nr,restore,subplots)

% Arc end points
A = [0 Section.h1+Section.h2];
B = [sin(Section.a1)*Section.r1, Section.r1zcenter+cos(Section.a1)*Section.r1];
B2 = [Section.r2ycenter+sin(Section.a1)*Section.r2, Section.r2zcenter+cos(Section.a1)*Section.r2];
C = [sin(Section.a3)*Section.r3, Section.r3zcenter-cos(Section.a3)*Section.r3];
C2 = [Section.r2ycenter+sin(Section.a3)*Section.r2, Section.r2zcenter-cos(Section.a3)*Section.r2];
D = [0 -Section.h3];
arcPoints = [A; B; B2; C; C2; D];

% Arcs
da = 0:0.01:1;
arc1points = [sin(da*Section.a1)*Section.r1; cos(da*Section.a1)*Section.r1 + Section.r1zcenter];
arc2points = [sin(da*Section.a2+Section.a1)*Section.r2 + Section.r2ycenter; cos(da*Section.a2+Section.a1)*Section.r2 + Section.r2zcenter];
arc3points = [sin(da*Section.a3)*Section.r3; -cos(da*Section.a3)*Section.r3 + Section.r3zcenter];

% plots
if Depth
    if restore; clf; end
    if subplots; subplot(2,2,[1,2]); end
    hold on
    x = Section.x0;
    xarc = x * ones(1,length(arc1points(1,:)));
    plot3(x*ones(6,1),arcPoints(:,1),arcPoints(:,2),'ok')
    plot3(xarc,arc1points(1,:),arc1points(2,:),'k');
    plot3(xarc,arc2points(1,:),arc2points(2,:),'k');
    plot3(xarc,arc3points(1,:),arc3points(2,:),'k');
    hold off
    view(-55,5)
    title('All sections')
else
    if restore; clf; end
    hold on
    plot(arcPoints(:,1),arcPoints(:,2),'ok')
    plot(arc1points(1,:),arc1points(2,:),'k');
    plot(arc2points(1,:),arc2points(2,:),'k');
    plot(arc3points(1,:),arc3points(2,:),'k');
    hold off
    title('Local section')
end

axis equal


end