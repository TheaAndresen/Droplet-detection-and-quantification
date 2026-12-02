
// Choose folder that user want to analyse, creating list of files from folder:
inputDir = getDirectory("Choose input folder");
fileList = getFileList(inputDir);

// Selected path is shown and user needs to accept before going further:
waitForUser("Selected directory", inputDir);

// Initialise output folders (Overlay, results and ROIs) for saving outputs in input directory:
// Initialise CSV outputs (droplets and summary, with header) in results folder
// One CSV per folder, summarizing the data for all pictures in the choosen folder
// If one csv per file is wanted the code should be updated!
outputDir = inputDir + "Overlays/";
File.makeDirectory(outputDir);

resultsDir = inputDir + "Results/";
File.makeDirectory(resultsDir);
dropletCSV = resultsDir + "droplets.csv";
summaryCSV = resultsDir + "summary.csv";
File.saveString(
    "Image;DropletID;Area_um2;X_um;Y_um;Circ;Feret_um;MinFeret_um\n",
    dropletCSV);
File.saveString(
    "Image;AutoCount;Deleted;Added;FinalCount;Status\n",
    summaryCSV);

roiDir = inputDir + "ROIs/";
File.makeDirectory(roiDir);

// More → Options… → Use ROI names as labels
RoiManager.useNamesAsLabels(true);

// Counting droplets in every .nd2 file in fileList
for (i = 0; i < fileList.length; i++) {

    if (endsWith(fileList[i], ".nd2")) {
		
		// Saving the title of the file:
        open(inputDir + fileList[i]);
        title = getTitle();
		
		// Reseting ROI manager
        roiManager("Reset");
		
		// KEEP ORIGINAL IMAGE UNTOUCHED
		// Make copy for automatic droplet count
		analysisTitle = "ANALYSIS_" + title;
		run("Duplicate...", "title=[" + analysisTitle + "]");
		
		// Working on copy
		selectWindow(analysisTitle);
		
		// ANALYSIS
		// Making auto threshold with method Huang2 white (other methods could be tested as well)
        setOption("ScaleConversions", true);
        run("8-bit");
        run("Auto Threshold", "method=Huang2 white");
		
		// Analyzing thresholded picture with analyze particles tool in fiji to detect "particles" here droplets
		// Only allowing droplet size of 500-2500 µm^2, circularity of 0,5-1
		// show = nothing: A separate results image showing the detected particles is not displayed
		// clear: clears any existing results from the Results table before adding new measurements
		// exclude: Particles touching the edge of image is excluded from the analysis
		// include: "Holes" (dark spots) inside droplets are included when area and other measurements are calculated
		// add: all detected particles are added to the ROI Manager as ROIs
		run("Analyze Particles...",
   			"size=500-2500 circularity=0.50-1.00 show=Nothing clear exclude include add");
            // 10x drop size >850 and <1350, 40x drop size >800 and <1350
            // based on manual analysis of one picture from each objective
            // size scale: µm^2
        
        // Renaming numbers in ROI manager - so picture with labels is less crowded
		n = roiManager("count");
		for (j = 0; j < n; j++) {
		    id = j + 1;
		
		    if (id < 10)
		        name = "000" + id;
		    else if (id < 100)
		        name = "00" + id;
		    else if (id < 1000)
		        name = "0" + id;
		    else
		        name = "" + id;
		
		    roiManager("Select", j);
		    roiManager("Rename", name);
		}
		
		// Closing threshold/analysis image
		close();
		
		// Show automatic counted droplets on original microscope picture
		// count automatic detected droplets
		selectWindow(title);
		roiManager("Show All with labels");
		automaticCount = roiManager("count");
		
		waitForUser(
		    "Manual QC",
		    "Delete wrong droplets.\n\n" +
		    "Then select the Multi-point Tool\n" +
		    "and click once in each missing droplet.\n\n" +
		    "Press OK when finished."
		);
		
		autoRemaining = roiManager("count");
		manualDeleted = automaticCount - autoRemaining;
		
		Dialog.create("Missing droplets");
		Dialog.addNumber(
		    "How many droplets were missing?",
		    0
		);
		Dialog.show();
		
		manualAdded = Dialog.getNumber();
		
		finalCount = autoRemaining + manualAdded;
		
		// Showing final counts and asks if picture is accepted/rejected or if user want's to start over:
		Dialog.create("Quality Control");
		Dialog.addMessage(
		    "Auto: " + automaticCount +
		    "\nDeleted: " + manualDeleted +
		    "\nAdded: " + manualAdded +
		    "\nFinal: " + finalCount
		);
		Dialog.addChoice("Action:",
		    newArray("Accept", "Reject", "Start over"),
		    "Accept");
		Dialog.show();
		
		decision = Dialog.getChoice();
		
		if (decision == "Reject") {
		    File.append(
		        title + ";" +
		        automaticCount + ";" +
		        manualDeleted + ";" +
		        manualAdded + ";" +
		        finalCount + ";" +
		        "REJECTED\n",
		        summaryCSV
		    );
		
		    close();
		    roiManager("Reset");
		    continue;
		}
	
		if (decision == "Start over") {
	
		    close();
		    roiManager("Reset");
		
		    i = i - 1;      // same picture is opened again
		    continue;
		}
		
		File.append(
		    title + ";" +
		    automaticCount + ";" +
		    manualDeleted + ";" +
		    manualAdded + ";" +
		    finalCount+ ";" +
		    "ACCEPTED\n",
		    summaryCSV
		);
		
		// Renaming numbers in ROI manager - so result csv and picture with labels is less crowded
		n = roiManager("count");
		for (j = 0; j < n; j++) {
		    id = j + 1;
		
		    if (id < 10)
		        name = "000" + id;
		    else if (id < 100)
		        name = "00" + id;
		    else if (id < 1000)
		        name = "0" + id;
		    else
		        name = "" + id;
		
		    roiManager("Select", j);
		    roiManager("Rename", name);
		}
   	        
		// Save ROIs as a ZIP file:
		roiManager("save",
			roiDir + replace(title, ".nd2", "_ROIs.zip"));
		
				selectWindow(title);
		
		// Defining measurements of ROIs
		run("Set Measurements...",
    		"area centroid shape feret's redirect=None decimal=3");
			// Measurements / units:
			//
			// Area       = Droplet area [µm^2]
			// X          = X-coordinate of centroid [µm]
			// Y          = Y-coordinate of centroid [µm]
			// Circ.      = Circularity [0-1], 1 = perfect circle
			// Feret      = Maximum Feret diameter [µm]
			// MinFeret   = Minimum Feret diameter [µm]	
		
		// Clearing results if there is previous results from previous picture
		run("Clear Results");
		
		// Measuring all ROIs from picture
		roiManager("Select All");
		roiManager("Measure");
		
		// Removing unwanted columns from results table
		Table.deleteColumn("FeretX");
		Table.deleteColumn("FeretY");
		Table.deleteColumn("FeretAngle");
		Table.deleteColumn("AR");
		Table.deleteColumn("Round");
		Table.deleteColumn("Solidity");
		Table.update();
		
		// SAVING DROPLET DATA
		if (nResults != autoRemaining)
    		exit("Results table does not match ROI count.");
    		
		for (r = 0; r < nResults; r++) {
		
		    // Get permanent ROI name, e.g. 0001
			roiManager("Select", r);
			dropletID = call(
			    "ij.plugin.frame.RoiManager.getName",
			    r
			);
			
		    File.append(
		        title + ";" +
		        dropletID + ";" +
		        getResult("Area", r) + ";" +
		        getResult("X", r) + ";" +
		        getResult("Y", r) + ";" +
		        getResult("Circ.", r) + ";" +
		        getResult("Feret", r) + ";" +
		        getResult("MinFeret", r) + "\n",
		        dropletCSV
		    );
		}
		    
		// Saving image without labels but with yellow circles
		selectWindow(title);
		run("Remove Overlay");
		
		// Create overlay from ROI manager
		run("From ROI Manager");
		
		// No labels
		Overlay.drawLabels(false);
		
		// Duplicate image together with overlay
		run("Duplicate...", "title=_NO_LABELS");
		
		selectWindow("_NO_LABELS");
		run("Flatten");
		
		saveAs("PNG",
		    outputDir + replace(title, ".nd2", "_no_labels.png"));
		
		close(); // closes flattened image

		// Clean original picture
		selectWindow(title);
		run("Remove Overlay");
		
		// Saving image with labels:
		selectWindow(title);
		
		roiManager("Show None");
		roiManager("Show All with labels");
		
		run("Flatten");
		rename("_LABELS");
		
		saveAs("PNG",
		    outputDir + replace(title, ".nd2", "_labels.png"));
		 
		close(); // closes flattened image

		
		// Close remaining windows and reseting ROI manager
		if (isOpen("_NO_LABELS")) {
		    selectWindow("_NO_LABELS");
		    close();
		}
		
		if (isOpen("_LABELS")) {
		    selectWindow("_LABELS");
		    close();
		}
		
		if (isOpen("Results")) {
		    selectWindow("Results");
		    run("Close");
		}
		
		if (isOpen(title)) {
		    selectWindow(title);
		    close();
		}
		
		roiManager("Reset");
		}
    }

print("Finished");

