function RefLinePlotter(obj)
%% This function plots the top, side and front view of the reference aircraft by the same name as the current Initiator design.
% - It then overlays a line drawing of the Iniitator aircraft over the reference in order to do visual checks
% - Reference aircraft images must be stored with the same name as the Initiator aircaft in folder \Validation\ReferenceImages
% - If scaling factors have already been input for the aircraft at hand they are loaded
% - If it is the first time a reference image is loaded the user is asked 
%   to input the width and height of the images in physical meters in order to scale them correctly
% - Additionally the distance from the bottom of the side view to the cabin floor is needed to set the Z-datum
% - Lastly a cutoff colour value between 0 -> 255 is needed to apply a suitable pixel filtering for the images at hand
%   These parameters can be set iteratively in order to tweak values and achieve an accurate result
% - Scaling factors will then be saved for future use as they will not change and are linked to the reference image.

%%
name = obj.Aircraft.Name;
name = erase(name,'-');
% loat mat file with stored physical image sizes and scaling factors
load 'Validation/ReferenceImages/ImageScalingFactors'
% scalingFac is loaded from the mat file
ACnames = fieldnames(scalingFac);

while true
    
if any(strcmp(ACnames,name))
    % factors already exist so can be used
    adjustmentFlag = false;
else
    % prompt user to input dimensions and factors of new reference images
    prompt{1} = 'Width of top view [m]';
    prompt{2} = 'Height of top view [m]';
    prompt{3} = 'Width of side view [m]';
    prompt{4} = 'Height of side view [m]';
    prompt{5} = 'Width of front view [m]';
    prompt{6} = 'Height of front view [m]';
    prompt{7} = 'Cabin Z offset [m]';
    prompt{8} = 'Line colour cut-off';
    
    if exist('defIn','var')
        in = inputdlg(prompt,'Reference figure lengths',1,defIn);
    else
        in = inputdlg(prompt,'Reference figure lengths');
    end
    defIn = in;
    scalingFac.(name).TopWidth = str2double(in{1});
    scalingFac.(name).TopHeight = str2double(in{2});
    scalingFac.(name).SideWidth = str2double(in{3});
    scalingFac.(name).SideHeight = str2double(in{4});
    scalingFac.(name).FrontWidth = str2double(in{5});
    scalingFac.(name).FrontHeight = str2double(in{6});
    scalingFac.(name).CabinOffset = str2double(in{7});
    scalingFac.(name).Color = str2double(in{8});
    
    adjustmentFlag = true;
    saveScaleFac = true;
end

% read in the referemce image files
top = imread(['Validation/ReferenceImages/',name,'/',name,'Top.jpg']);
side = imread(['Validation/ReferenceImages/',name,'/',name,'Side.jpg']);
front = imread(['Validation/ReferenceImages/',name,'/',name,'Front.jpg']);
% gather image properties
topInfo = imfinfo(['Validation/ReferenceImages/',name,'/',name,'Top.jpg']);
sideInfo = imfinfo(['Validation/ReferenceImages/',name,'/',name,'Side.jpg']);
frontInfo = imfinfo(['Validation/ReferenceImages/',name,'/',name,'Front.jpg']);

% find all red pixels smaller than cutoff value - can be any colour line 
% (mostly blue or black), the red pixel values work better than green or blue (RGB)
% this extracts the lines in the image according to their colour relative to the background pixels
% allows for the pixels to be plotted at correct scaled position on the correct figure axis (YZ for example)
topLines = top(:,:,1) < scalingFac.(name).Color;
[yTop,xTop] = find(topLines);

sideLines = side(:,:,1) < scalingFac.(name).Color;
[zSide,xSide] = find(sideLines);

frontLines = front(:,:,1) < scalingFac.(name).Color;
[zFront,yFront] = find(frontLines);

% open and assign axis handles for top, side and front view
ht = figure;
ht.Name = 'Top view';
topAX = gca;
axis equal
hold on
view(0,90)
hs = figure;
hs.Name = 'Side view';
sideAX = gca;
axis equal
hold on
view(0,0)
hf = figure;
hf.Name = 'Front view';
frontAX = gca;
axis equal
hold on
view(-90,0)

% plot reference images at the correct scale (scale = physical image dimension / no. pixels in that direction)
% top view
plot(topAX,xTop*(scalingFac.(name).TopWidth/topInfo.Width),yTop*(scalingFac.(name).TopHeight/topInfo.Height)-(scalingFac.(name).TopHeight/2),'r.','MarkerSize',0.1)
% side view
plot3(sideAX,xSide*(scalingFac.(name).SideWidth/sideInfo.Width),zeros(length(xSide),1),-1*(zSide*(scalingFac.(name).SideHeight/sideInfo.Height)-scalingFac.(name).SideHeight+scalingFac.(name).CabinOffset),'r.','MarkerSize',0.1)
% front view
plot3(frontAX,scalingFac.(name).FrontWidth*0.4*ones(length(yFront),1),yFront*(scalingFac.(name).FrontWidth/frontInfo.Width)-(scalingFac.(name).FrontWidth/2),-1*(zFront*(scalingFac.(name).FrontHeight/frontInfo.Height)-scalingFac.(name).FrontHeight+scalingFac.(name).CabinOffset),'r.','MarkerSize',0.1)

if adjustmentFlag
    an = questdlg({'Is reference image scaling and color selection ok?','No to redo, cancel to NOT save scaling factors'});
    if strcmp(an,'No')
        adjustmentFlag = true;
    elseif strcmp(an,'Yes')
        break
    else
        saveScaleFac = false;
        break
    end
else
    break
end

end

if saveScaleFac
    save('Validation/ReferenceImages/ImageScalingFactors','scalingFac');
end
% call the Initiator line plotter with the assigned figure handles to plot the initiator geometry over the reference views
plotToolH = obj.Controller.getModuleHandle('PlotTool');
plotToolH.plotLineGeometry(false,ht,hs,hf)

end