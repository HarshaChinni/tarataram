import 'package:material_ui/material_ui.dart';
import 'package:tarataram/core/ui.dart';

import 'recipe_transcription.dart';

String recipeTranscriptionStageLabel(
  BuildContext context,
  RecipeTranscriptionStage stage,
) => switch (stage) {
  RecipeTranscriptionStage.preparing => tr(
    context,
    'Preparing audio…',
    'ఆడియో సిద్ధమవుతోంది…',
  ),
  RecipeTranscriptionStage.downloading => tr(
    context,
    'Downloading the speech model for this device…',
    'ఈ పరికరం కోసం మాటల గుర్తింపు మోడల్ డౌన్‌లోడ్ అవుతోంది…',
  ),
  RecipeTranscriptionStage.transcribing => tr(
    context,
    'Turning speech into text…',
    'మాటలను వచనంగా మారుస్తోంది…',
  ),
};

String recipeTranscriptionFailureLabel(
  BuildContext context,
  RecipeTranscriptionFailure failure,
) => switch (failure) {
  RecipeTranscriptionFailure.unavailable => tr(
    context,
    'Speech transcription is available in the mobile app.',
    'మాటలను వచనంగా మార్చే సదుపాయం మొబైల్ యాప్‌లో అందుబాటులో ఉంది.',
  ),
  RecipeTranscriptionFailure.busy => tr(
    context,
    'Wait for the current transcription to finish.',
    'ప్రస్తుత మాటల గుర్తింపు పూర్తయ్యే వరకు వేచి ఉండండి.',
  ),
  RecipeTranscriptionFailure.modelDownload => tr(
    context,
    'The speech model could not be downloaded. Check your connection and try again.',
    'మాటల గుర్తింపు మోడల్ డౌన్‌లోడ్ కాలేదు. ఇంటర్నెట్ కనెక్షన్‌ను తనిఖీ చేసి మళ్లీ ప్రయత్నించండి.',
  ),
  RecipeTranscriptionFailure.invalidAudio => tr(
    context,
    'This audio could not be read.',
    'ఈ ఆడియోను చదవలేకపోయాము.',
  ),
  RecipeTranscriptionFailure.noSpeech => tr(
    context,
    'No speech was recognized. Try clearer audio.',
    'మాటలు గుర్తించలేదు. మరింత స్పష్టమైన ఆడియోతో ప్రయత్నించండి.',
  ),
  RecipeTranscriptionFailure.failed => tr(
    context,
    'The speech could not be transcribed. Try again.',
    'మాటలను వచనంగా మార్చలేకపోయాము. మళ్లీ ప్రయత్నించండి.',
  ),
};
