// // The EventsBlock widget displays information about an event, including its time, title, description, host, and a thumbnail image. It also provides buttons for the user to add or remove the event from their reminders. The widget interacts with an API service to perform these actions.
// //
// // Use Case
// // Event Information Display: Shows event details like time, title, description, and host.
// // Reminders: Allows users to add or remove events from their reminders.
// // Image Display: Displays the event's thumbnail image.
// // Styling: Uses custom styles for text and buttons.
//
// import 'package:flutter/material.dart';
// import 'package:intl/intl.dart';
// import 'package:pov/models/event.dart';
// import 'package:pov/providers/EventProvider.dart';
// import 'package:pov/widgets/profile/CircleAvatarAndName.dart';
// import 'package:pov/widgets/buttons/GenericButton.dart';
// import 'package:provider/provider.dart';
//
// class EventsBlock extends StatelessWidget {
//   final Event event;
//   final bool reminder;
//   final bool inverted;
//   final String? buttonText;
//
//   EventsBlock({
//     Key? key,
//     required this.event,
//     this.reminder = true,
//     this.inverted = false,
//     this.buttonText,
//   }) : super(key: key);
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final textTheme = theme.textTheme;
//     final colorScheme = theme.colorScheme;
//     final formattedDateTime =
//         DateFormat('EEE dd MMM yyyy').format(event.startTime).toUpperCase();
//     final spectatorPk =
//         context.read<EventProvider>().eventService.apiService.spectator!.pk;
//     final isInRemindMe = event.isInRemindMeList;
//
//     return Stack(
//       alignment: Alignment.centerLeft,
//       children: [
//         Container(
//           height: 223,
//           width: double.infinity,
//           decoration: BoxDecoration(
//             borderRadius: BorderRadius.circular(12),
//             color: const Color(0xFF242424),
//           ),
//           child: Padding(
//             padding: const EdgeInsets.only(left: 130, top: 11, right: 10),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   'Time: $formattedDateTime',
//                   style: textTheme.bodySmall!
//                       .copyWith(color: colorScheme.onSurface.withOpacity(0.6)),
//                 ),
//                 const SizedBox(height: 5),
//                 Text(
//                   event.title,
//                   style: textTheme.headlineSmall!
//                       .copyWith(color: colorScheme.onSurface),
//                 ),
//                 const SizedBox(height: 5),
//                 Text(
//                   event.description,
//                   style: textTheme.bodySmall!
//                       .copyWith(color: colorScheme.onSurface.withOpacity(0.6)),
//                   overflow: TextOverflow.ellipsis,
//                   maxLines: 2,
//                 ),
//                 const SizedBox(height: 5),
//                 const Text(
//                   'Hosted By:',
//                   style: TextStyle(fontSize: 14, color: Color(0xFFE2E2E2)),
//                 ),
//                 const SizedBox(height: 12),
//                 CircleAvatarAndName(creator: event.creator!),
//                 const SizedBox(height: 12),
//                 if (!inverted)
//                   GenericButton(
//                     action: () async {
//                       if (reminder) {
//                         await context
//                             .read<EventProvider>()
//                             .toggleReminder(event, spectatorPk);
//                       }
//                     },
//                     width: 242,
//                     height: 41,
//                     child: Center(
//                       child: Text(
//                         reminder
//                             ? (isInRemindMe ? 'Added!' : 'Remind me')
//                             : buttonText!,
//                         style:
//                             textTheme.labelLarge!.copyWith(color: Colors.white),
//                       ),
//                     ),
//                   )
//                 else
//                   GenericButtonInverted(
//                     action: () async {
//                       if (reminder) {
//                         await context
//                             .read<EventProvider>()
//                             .toggleReminder(event, spectatorPk);
//                       }
//                     },
//                     width: 242,
//                     height: 41,
//                     child: Center(
//                       child: Text(
//                         reminder
//                             ? (isInRemindMe ? 'Added!' : 'Remind me')
//                             : buttonText!,
//                         style: textTheme.labelLarge!
//                             .copyWith(color: theme.primaryColor),
//                       ),
//                     ),
//                   ),
//                 const SizedBox(height: 20),
//               ],
//             ),
//           ),
//         ),
//         SizedBox(
//           width: 121,
//           height: 224,
//           child: Container(
//             width: 120,
//             height: 223,
//             decoration: const BoxDecoration(
//               borderRadius: BorderRadius.only(
//                 topLeft: Radius.circular(12),
//                 bottomLeft: Radius.circular(12),
//                 bottomRight: Radius.circular(12),
//               ),
//             ),
//             child: ClipRRect(
//               borderRadius: const BorderRadius.only(
//                 topLeft: Radius.circular(12),
//                 bottomLeft: Radius.circular(12),
//               ),
//               child: Image.network(
//                 event.vision!.thumbnail,
//                 fit: BoxFit.cover,
//               ),
//             ),
//           ),
//         ),
//       ],
//     );
//   }
// }
