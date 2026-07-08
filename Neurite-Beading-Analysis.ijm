// ============================================================================
// Neurite Beading/Varicosity Analysis
// ============================================================================
//
// Description:
// Semi-automated Fiji macro for quantifying neurite beads and
// mitochondrial occupancy within individual beads from
// fluorescence microscopy images.
//
// Outputs:
// - Overlay images showing traced neurites and analysed beads
// - Binary mitochondrial masks
// - Per-varicosity CSV measurements
//
// Measurements:
// - Neurite length
// - Mean neurite width (average of three measurements)
// - Bead area
// - Feret diameter
// - Major and minor axis
// - Relative swelling (minor axis / mean neurite width)
// - Mitochondrial area fraction within each bead
// - Estimated mitochondrial area within each bead
// - Mito-positive classification
//
// Author:
// Marnie Maddock (mlm715@uowmail.edu.au)
// University of Wollongong
//
// Date:
// 2026-07-08
//
// License:
// MIT License
//
// ============================================================================
// Requirements
// ============================================================================
//
// This macro was developed and tested using:
//
// • Fiji/ImageJ 1.54p
// • Java 8 (1.8.0_322, 64-bit)
// • 3D Adaptive Threshold plugin
//
// The 3D Adaptive Threshold plugin is currently compatible with
// Java 8. Newer Fiji releases bundled with Java 21 or later may
// not load the plugin correctly or may fail during execution. 
//
// If you encounter errors related to the 3D Threshold command 
// use Fiji 1.54p with Java 8.
//
// 3D Adaptive Threshold plugin. FOllowing download instructions here:
// https://imagej.net/plugins/3d-adaptive-threshold
//
// Users wishing to use a different thresholding approach can
// comment out apply3DThreshold() and substitute an alternative
// thresholding method.  For example:
// setAutoThreshold("Otsu dark");
// run("Convert to Mask");

// ============================================================================
// ============================================================================
// Images are expected to contain four channels:
//
// C1 = Nuclei
// C2 = Mitochondria
// C3 = Cell membrane
// C4 = Transmitted light (TL)
//
// Channel assignments can be modified if required.
// ============================================================================


// -------------------------
// Create output directories
// -------------------------
dir1 = getDirectory("Choose Source Directory of original images");
resultsDir = dir1+"ROIs/";
File.makeDirectory(resultsDir);
dir2 = resultsDir;
dir4 = dir1+"CSV_results/";
// Set the parameters once
parameters = setParameters();
File.makeDirectory(dir4);
list2 = getFileList(dir2);

// -------------------------
// Process Folder of tif images
// -------------------------
processFolder(dir1, parameters);
function processFolder(dir1, parameters) {
    list = getFileList(dir1);
    list = Array.sort(list);
    for (i = 0; i < list.length; i++) {
        if (endsWith(list[i], ".tif")) {
            processFile(dir1, dir2, list[i], parameters);
        }
    }
} 


// -------------------------
// Ask user for threshold parameters
// -------------------------
// Function to set parameters using a dialog box
function setParameters() {
    // Create a dialog to get user input
    Dialog.create("Set Parameters for 3D Threshold");

    // Add message with help text
    Dialog.addMessage("Please go to the Mitochondrial Analyzer to find optimal parameters using Threshold Optimize.");

    // Add numeric fields for each parameter
    Dialog.addNumber("Rolling (microns)", 1.25);
    Dialog.addNumber("Sigma radius", 0.50);
    Dialog.addNumber("Adjust gamma", 0.80);
    Dialog.addNumber("Block size (microns)", 1.25);
    Dialog.addNumber("C-value", 4);
    Dialog.addNumber("Outlier radius (Pixels)", 0.5);

	// Add drop-down menu for method
    methods = newArray("Mean", "Median", "MidGrey", "[Weighted Mean]");
    Dialog.addChoice("Method", methods, "[Weighted Mean]");
    
    // Show the dialog and get the user input
    Dialog.show();

    // Retrieve the values entered by the user
    params = newArray(7);
    params[0] = Dialog.getNumber();
    params[1] = Dialog.getNumber();
    params[2] = Dialog.getNumber();
    params[3] = Dialog.getNumber();
    params[4] = Dialog.getNumber();
    params[5] = Dialog.getNumber();
     params[6] = Dialog.getChoice();
    
    return params;
}

// Function to apply 3D Threshold with the given parameters
function apply3DThreshold(params) {
    command = "subtract rolling=" + params[0] + " sigma radius=" + params[1] + 
              " enhance max=1.40 scale_0=2.600 from=0.50 to=0.80" +
              " adjust gamma=" + params[2] + " method=" + params[6] + " block=" + 
              params[3] + " c-value=" + params[4] + " despeckle remove fill outlier=" + params[5] + " show";
    run("3D Threshold", command);
}

// -------------------------
// Process all TIFF images
// -------------------------
function processFile(dir1, dir2, file, parameters){
	open(dir1 + File.separator + file);
	print(dir1 + File.separator + file);

	//Split channels and rename		
	originalTitle = getTitle();
	run("Split Channels");
	selectWindow("C1-" + originalTitle);
	rename("Nuclei");
	selectWindow("C2-" + originalTitle);
	rename("Mito");
	selectWindow("C3-" + originalTitle);
	rename("CellMembrane");
	selectWindow("C4-" + originalTitle);
	rename("TL");
	run("Duplicate...", "title=TL_Original");
	// Ask whether to analyse this image
	Dialog.create("Analyse image?");
	Dialog.addMessage("Image: " + file);
	Dialog.addChoice("Analyse this image?", newArray("Yes", "No"), "Yes");
	Dialog.show();
	
	analyseChoice = Dialog.getChoice();
	
	if (analyseChoice == "No") {
	    print("Skipping: " + file);
	    close("*");
	    return;
	}
	// ---- start from known image ----
	selectWindow("TL");

    // Get stack info
	getDimensions(w, h, c, s, f);
	isZ = (s > 1);

	// Ask which slices to analyse
	slicesToKeep = "1";

	if (s > 1) {

	    selectWindow("TL");
	    setSlice(1);
	
	    waitForUser(
	        "Inspect Z-stack",
	        "Image: " + originalTitle + "\n\n" +
	        "Use the Z-slider to inspect the stack.\n" +
	        "Write down the slices you want to analyse.\n\n" +
	        "Example: 1,3,7,8\n\n" +
	        "Click OK when you are ready to enter the slice numbers."
	    );
	
	    Dialog.create("Select Z slices for " + originalTitle);
	    Dialog.addMessage(
	        "Total slices: " + s + "\n\n" +
	        "Enter slices to analyse as individual images.\n" +
	        "Use commas for non-contiguous slices.\n" +
	        "Example: 1,3,7,8"
	    );
	    Dialog.addString("Slices to analyse", "");
	    Dialog.show();
	
	    slicesToKeep = Dialog.getString();
	
	    if (slicesToKeep == "") {
	        slicesToKeep = "" + getSliceNumber();
	    }
	}

	sliceList = split(slicesToKeep, ",");
	
	csvPath = dir4 + replace(originalTitle, ".tif", "") + "_varicosities.csv";
	
	
	header =
	    "Image,Slice,Neurite_ID,Neurite_length_um,Neurite_shaft_width_um," +
	    "Varicosity_ID,Varicosity_area_um2,Varicosity_feret_diameter_um," +
	    "Varicosity_major_um,Varicosity_minor_um,Varicosity_angle,Relative_swelling," +
	    "Mito_mean_intensity,Mito_area_fraction_percent,Mito_area_inside_varicosity_um2,Varicosity_status\n";
	    
	    File.saveString(header, csvPath);
	    
    for (z = 0; z < sliceList.length; z++) {
        sliceNum = parseInt(sliceList[z]);

        analyseSlice(originalTitle, sliceNum, csvPath, parameters);
    }

    close("*");
}

function analyseSlice(originalTitle, sliceNum, csvPath, parameters) {

    roiManager("Reset");
    run("Clear Results");
    
    // Prepare displayed images
    selectWindow("TL");
    setSlice(sliceNum);
    run("Enhance Contrast", "saturated=0.35");
  	run("Remove Overlay");
    selectWindow("Mito");
    setSlice(sliceNum);
    run("Enhance Contrast", "saturated=0.35");
  	run("Remove Overlay");
    // Make mitochondrial binary mask for area occupancy
    selectWindow("Mito");
    getDimensions(width, height, channels, slices, frames);
    if (slices > 1) {
	    run("Z Project...", "projection=[Max Intensity]");
	    run("Enhance Local Contrast (CLAHE)", "blocksize=63 histogram=256 maximum=1.40 mask=*None*");
	    run("Duplicate...", "title=Mito_mask");
	} else {
		run("Enhance Local Contrast (CLAHE)", "blocksize=63 histogram=256 maximum=1.40 mask=*None*");
		run("Duplicate...", "title=Mito_mask");
	}

    apply3DThreshold(parameters);
    rename("Mito_mask");
    


    neuriteID = 1;

    while (true) {
		selectWindow("TL");
        Dialog.create("Analyse another neurite?");
        Dialog.addChoice("Continue?", newArray("Yes", "No"), "Yes");
        Dialog.show();

        choice = Dialog.getChoice();

        if (choice == "No") {
            break;
        }

        roiManager("Reset");

        // ----------------------------
        // 1. Draw neurite
        // ----------------------------
        selectWindow("TL");
        setSlice(sliceNum);
        setTool("polyline");

        waitForUser(
            "Draw neurite_" + neuriteID,
            "Draw a segmented line along the neurite you want to analyse.\n\n" +
            "Use the TL image.\n\n" +
            "When finished, click OK."
        );

        run("Set Measurements...", "area mean feret's fit redirect=None decimal=3");
        // Add neurite line to overlay so you can see it later
        run("Add Selection...");
        run("Measure");

        neuriteLength = getResult("Length", nResults - 1);
        
        // ----------------------------
		// 1b. Measure neurite shaft width
		// ----------------------------
		shaftWidthTotal = 0;
		nShaftMeasures = 3;
		
		selectWindow("TL");
		setSlice(sliceNum);
		setTool("line");
		
		for (sw = 1; sw <= nShaftMeasures; sw++) {
		
		    waitForUser(
		        "Measure shaft width " + sw + " for neurite_" + neuriteID,
		        "Draw a short straight line across the neurite shaft.\n\n" +
		        "Avoid varicosities, branch points, and crossings.\n\n" +
		        "Click OK when finished."
		    );
		
		    run("Measure");
		    shaftWidth = getResult("Length", nResults - 1);
		    shaftWidthTotal = shaftWidthTotal + shaftWidth;
		
		    // keep width marks visible
		    run("Add Selection...");
		}
		
		neuriteShaftWidth = shaftWidthTotal / nShaftMeasures;

		// Also show neurite line on Mito and mask
        selectWindow("Mito");
        setSlice(sliceNum);
        run("Restore Selection");
        run("Add Selection...");

        selectWindow("Mito_mask");
        run("Restore Selection");
        run("Add Selection...");
        
        // ----------------------------
        // 2. Draw varicosities
        // ----------------------------
        selectWindow("TL");
        setSlice(sliceNum);
        setTool("ellipse");

        waitForUser(
            "Draw varicosities for neurite_" + neuriteID,
            "Draw ellipse ROIs around each varicosity on this neurite.\n\n" +
            "After drawing each ellipse, press 't' to add it to ROI Manager.\n\n" +
            "When all varicosities for this neurite are added, click OK."
        );

        nVar = roiManager("count");

		if (nVar == 0) {
		
		    line =
		        originalTitle + "," +
		        sliceNum + "," +
		        neuriteID + "," +
		        neuriteLength + "," +
		        neuriteShaftWidth + "," +
		        0 + "," +          // Varicosity_ID
		        0 + "," +          // Varicosity_area_um2
		        0 + "," +          // Varicosity_feret_diameter_um
		        0 + "," +          // Varicosity_major_um
		        0 + "," +          // Varicosity_minor_um
		        0 + "," +          // Varicosity_angle
		        0 + "," +          // Mito_raw_mean_intensity
		        0 + "," +          // Mito_area_fraction_percent
		        0 + "," +          // Mito_area_inside_varicosity_um2
		        0 + "," +
		        "No_varicosities\n";
		
		    File.append(line, csvPath);
		
		    print(
		        "Saved neurite_" + neuriteID +
		        ": length = " + neuriteLength +
		        " um, varicosities = 0"
		    );
		
		    neuriteID++;
		    continue;
		}

		// Show ovals on original Mito and Mito_mask for checking
        selectWindow("Mito");
        setSlice(sliceNum);
        roiManager("Show All");

        selectWindow("Mito_mask");
        roiManager("Show All");
        waitForUser(
            "Check varicosity ROIs on mito images",
            "The ellipse ROIs are now shown on the original Mito image and Mito_mask.\n\n" +
            "Check that the mitochondrial mask matches the signal inside the varicosities.\n\n" +
            "Click OK to measure and save."
        );
        // ----------------------------
        // 3. Measure each varicosity
        // ----------------------------
        for (v = 0; v < nVar; v++) {

            varID = v + 1;

            // Measure varicosity morphology on CellMembrane image
            selectWindow("CellMembrane");
            setSlice(sliceNum);
            roiManager("Select", v);

            run("Set Measurements...", "area mean feret's fit redirect=None decimal=3");
            run("Measure");

            row = nResults - 1;

            varArea = getResult("Area", row);
            feret = getResult("Feret", row);
            major = getResult("Major", row);
            minor = getResult("Minor", row);
            relativeSwelling = minor / neuriteShaftWidth;
            angle = getResult("Angle", row);

			if (isNaN(getResult("Major", row)) == 0) {
                major = getResult("Major", row);
            }

            if (isNaN(getResult("Minor", row)) == 0) {
                minor = getResult("Minor", row);
            }

            if (isNaN(getResult("Angle", row)) == 0) {
                angle = getResult("Angle", row);
            }
            
            // Measure mitochondrial area fraction inside same ROI
            selectWindow("Mito_mask");
            roiManager("Select", v);

           getStatistics(areaMask, meanMask, minMask, maxMask, stdMask);

            mitoAreaFraction = (meanMask / 255) * 100;
            mitoArea = varArea * (mitoAreaFraction / 100);

            // Define mito-positive threshold
            mitoPositive = "No";
            if (mitoAreaFraction >= 5) {
                mitoPositive = "Yes";
            }

            line =
                originalTitle + "," +
                sliceNum + "," +
                neuriteID + "," +
                neuriteLength + "," +
                neuriteShaftWidth + "," +
                varID + "," +
                varArea + "," +
                feret + "," +
                major + "," +
                minor + "," +
                angle + "," +
                relativeSwelling + "," +
                meanMask + "," +
                mitoAreaFraction + "," +
                mitoArea + "," +
                mitoPositive + "\n";

            File.append(line, csvPath);
            
            // Permanently add this oval to overlays
            selectWindow("TL");
            setSlice(sliceNum);
            roiManager("Select", v);
            run("Add Selection...");

            selectWindow("Mito");
            setSlice(sliceNum);
            roiManager("Select", v);
            run("Add Selection...");

            selectWindow("Mito_mask");
            roiManager("Select", v);
            run("Add Selection...");
        }

        // Optional overlay display
        selectWindow("Mito");
        roiManager("Show All");

        print(
            "Neurite " + neuriteID +
            ": length = " + neuriteLength +
            " um, varicosities = " + nVar
        );

        neuriteID++;
    }

	// ----------------------------
	// Save final ROI overlay image
	// ----------------------------
	selectWindow("TL");
	setSlice(sliceNum);
	
	// make a flattened copy with overlays burned into image
	run("Flatten");
	
	flatTitle = getTitle();
	
	safeTitle = replace(originalTitle, ".tif", "");
	saveAs("TIFF", dir2 + safeTitle + "_slice_" + sliceNum + "_neurites_varicosities_overlay.tif");
	
	close(flatTitle);

    selectWindow("Mito_mask");
    close();
}



//close("*");
exit("Done");
