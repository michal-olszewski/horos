//
//  HorosTests.m
//  HorosTests
//
//  Created by Victor Saase on 14.08.21.
//  Copyright © 2021 The Horos Project. All rights reserved.
//

#import <XCTest/XCTest.h>
#import "../Horos/Sources/NSImage+OsiriX.h"
#import "../Horos/Sources/OsiriXToolbar.h"
#import "../Nitrogen/Sources/KBPopUpToolbarItem.h"

@interface NSObject (HorosTestsToolbarHelpers)
+ (long)exposedHeight;
+ (id)currentBrowser;
@end

@interface HorosTests : XCTestCase

@end

@implementation HorosTests

- (void)setUp {
    // Put setup code here. This method is called before the invocation of each test method in the class.
}

- (void)tearDown {
    // Put teardown code here. This method is called after the invocation of each test method in the class.
}

- (void)testExample {
    // This is an example of a functional test case.
    // Use XCTAssert and related functions to verify your tests produce the correct results.
}

- (void)testToolbarImageScalingPreservesCacheAndAspect {
    for (NSString *name in @[@"Import.pdf", @"Export.pdf", @"QueryRetrieve.pdf", @"Send.pdf", @"Burner.icns", @"Sync.pdf"]) {
        NSImage *raw = [NSImage imageNamed:name];
        XCTAssertNotNil(raw, @"Missing icon %@", name);
        NSSize origSize = raw.size;
        XCTAssertGreaterThan(MAX(origSize.width, origSize.height), 32.0);

        NSImage *scaled = [raw horos_imageScaledToMaxDimension:HorosToolbarIconMaxDimension];
        XCTAssertNotEqual(scaled, raw);
        XCTAssertLessThanOrEqual(scaled.size.width, HorosToolbarIconMaxDimension);
        XCTAssertLessThanOrEqual(scaled.size.height, HorosToolbarIconMaxDimension);
        XCTAssertGreaterThan(scaled.size.width, 0.0);
        XCTAssertGreaterThan(scaled.size.height, 0.0);

        // Shared NSImage cache must remain untouched.
        XCTAssertEqual([NSImage imageNamed:name].size.width, origSize.width);
        XCTAssertEqual([NSImage imageNamed:name].size.height, origSize.height);
    }

    NSImage *small = [[NSImage alloc] initWithSize:NSMakeSize(20.0, 16.0)];
    XCTAssertEqual([small horos_imageScaledToMaxDimension:HorosToolbarIconMaxDimension], small);
}

- (void)testOsiriXToolbarNormalizeAndCustomViewConstraints {
    NSToolbarItem *imgItem = [[NSToolbarItem alloc] initWithItemIdentifier:@"TestImg"];
    imgItem.image = [NSImage imageNamed:@"Import.pdf"];
    [OsiriXToolbar normalizeToolbarItem:imgItem];
    XCTAssertLessThanOrEqual(imgItem.image.size.width, HorosToolbarIconMaxDimension);
    XCTAssertLessThanOrEqual(imgItem.image.size.height, HorosToolbarIconMaxDimension);

    [OsiriXToolbar setScaledImage:[NSImage imageNamed:@"SyncLock.pdf"] forToolbarItem:imgItem];
    XCTAssertLessThanOrEqual(imgItem.image.size.width, HorosToolbarIconMaxDimension);
    XCTAssertLessThanOrEqual(imgItem.image.size.height, HorosToolbarIconMaxDimension);

    NSView *custom = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 196, 46)];
    NSToolbarItem *viewItem = [[NSToolbarItem alloc] initWithItemIdentifier:@"TestCustom"];
    [OsiriXToolbar configureCustomView:custom forToolbarItem:viewItem minWidth:196.0 maxWidth:296.0 height:46.0];
    [OsiriXToolbar configureCustomView:custom forToolbarItem:viewItem minWidth:196.0 maxWidth:296.0 height:46.0];
    XCTAssertNotEqual(viewItem.view, custom);
    XCTAssertEqual([OsiriXToolbar unwrappedCustomViewForToolbarItem:viewItem], custom);
    XCTAssertFalse(viewItem.view.translatesAutoresizingMaskIntoConstraints);
    XCTAssertFalse(custom.translatesAutoresizingMaskIntoConstraints);
    // Wrapper holds 3 sizing + 3 pinning constraints (6); custom holds its height constraint (1); 2nd call stays idempotent.
    XCTAssertEqual(viewItem.view.constraints.count, 6u);
    XCTAssertEqual(custom.constraints.count, 1u);
    XCTAssertEqual(viewItem.view.fittingSize.height, 50.0);
}

- (void)testToolbarDropdownNormalizationAndPadding {
    // 1. Single-row text dropdown gets bordered=NO, +12pt width headroom, and capsule padding.
    NSView *singleWrap = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 108, 26)];
    NSPopUpButton *singlePop = [[NSPopUpButton alloc] initWithFrame:NSMakeRect(0, 2, 106, 22) pullsDown:NO];
    [singlePop addItemsWithTitles:@[@"All modalities", @"CT", @"MR"]];
    singlePop.image = [NSImage imageNamed:@"Import.pdf"];
    [singleWrap addSubview:singlePop];

    NSToolbarItem *singleItem = [[NSToolbarItem alloc] initWithItemIdentifier:@"TestSinglePop"];
    [OsiriXToolbar configureCustomView:singleWrap forToolbarItem:singleItem];
    XCTAssertFalse(singlePop.isBordered);
    XCTAssertTrue((singlePop.autoresizingMask & NSViewWidthSizable) != 0);
    XCTAssertLessThanOrEqual(singlePop.image.size.width, HorosToolbarIconMaxDimension);
    XCTAssertLessThanOrEqual(singlePop.image.size.height, HorosToolbarIconMaxDimension);
    // origWidth 108 + 12 extra + 2 * 12 padX = 144; origHeight 26 + 2 * 3 padY = 32
    XCTAssertEqual(singleItem.view.fittingSize.width, 144.0);
    XCTAssertEqual(singleItem.view.fittingSize.height, 32.0);

    // 2. Stacked multi-dropdown view (WLWW-style) gets bordered=NO on all popups and 14pt horizontal padding.
    NSView *stacked = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 157, 47)];
    NSMutableArray<NSPopUpButton *> *stackedPops = [NSMutableArray array];
    for (int i = 0; i < 3; i++) {
        NSPopUpButton *pb = [[NSPopUpButton alloc] initWithFrame:NSMakeRect(57, -1 + i * 16, 100, 16) pullsDown:YES];
        [stacked addSubview:pb];
        [stackedPops addObject:pb];
    }
    NSToolbarItem *stackedItem = [[NSToolbarItem alloc] initWithItemIdentifier:@"TestStacked"];
    [OsiriXToolbar configureCustomView:stacked forToolbarItem:stackedItem];
    for (NSPopUpButton *pb in stackedPops) {
        XCTAssertFalse(pb.isBordered);
    }
    // origWidth 157 + 2 * 14 padX = 185; origHeight 47 + 2 * 2 padY = 51
    XCTAssertEqual(stackedItem.view.fittingSize.width, 185.0);
    XCTAssertEqual(stackedItem.view.fittingSize.height, 51.0);
}

- (void)testKBPopUpToolbarItemScaling {
    KBPopUpToolbarItem *item = [[KBPopUpToolbarItem alloc] initWithItemIdentifier:@"Sync"];
    item.image = [NSImage imageNamed:@"Sync.pdf"];
    XCTAssertNotNil(item.image);
    XCTAssertLessThanOrEqual(item.image.size.width, HorosToolbarIconMaxDimension);
    XCTAssertLessThanOrEqual(item.image.size.height, HorosToolbarIconMaxDimension);
    XCTAssertFalse(item.view.translatesAutoresizingMaskIntoConstraints);
    XCTAssertGreaterThanOrEqual(item.view.constraints.count, 2u);
}

- (void)testToolbarPanelAndBrowserToolbarSizing {
    id panelCls = NSClassFromString(@"ToolbarPanelController");
    XCTAssertNotNil(panelCls);
    long exposed = [panelCls exposedHeight];
    XCTAssertGreaterThanOrEqual(exposed, 80);

    id browserCls = NSClassFromString(@"BrowserController");
    id browser = [browserCls currentBrowser];
    if ([browser respondsToSelector:@selector(window)]) {
        NSToolbar *tb = [[browser window] toolbar];
        if (tb) {
            XCTAssertGreaterThan(tb.items.count, 0u);
            for (NSToolbarItem *it in tb.items) {
                if (it.view == nil && it.image != nil) {
                    XCTAssertLessThanOrEqual(it.image.size.width, HorosToolbarIconMaxDimension, @"Oversized toolbar image on %@", it.itemIdentifier);
                    XCTAssertLessThanOrEqual(it.image.size.height, HorosToolbarIconMaxDimension, @"Oversized toolbar image on %@", it.itemIdentifier);
                }
            }
        }
    }
}

- (void)testPerformanceExample {
    // This is an example of a performance test case.
    [self measureBlock:^{
        // Put the code you want to measure the time of here.
    }];
}

@end
